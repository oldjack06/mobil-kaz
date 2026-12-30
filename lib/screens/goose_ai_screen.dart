import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/goose_api_client.dart';

class GooseAiScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final String? initialPrompt;

  const GooseAiScreen({
    super.key,
    required this.session,
    required this.client,
    this.initialPrompt,
  });

  @override
  State<GooseAiScreen> createState() => _GooseAiScreenState();
}

class _GooseAiScreenState extends State<GooseAiScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  final List<_ChatMsg> _msgs = [
    const _ChatMsg(
      isUser: false,
      text: 'Merhaba! Çiftlik özeti, kuluçka raporu, siparişler, pazaryeri, kaynaklar veya CRM için sesli ya da yazılı soru sorabilirsin.',
      spoken: 'Merhaba! Çiftlik özeti, kuluçka raporu, siparişler, pazaryeri, kaynaklar veya CRM için soru sorabilirsin.',
    ),
  ];

  bool _loading = false;
  bool _ttsEnabled = true;
  bool _listening = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _initTts();
    final p = widget.initialPrompt?.trim();
    if (p != null && p.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(p));
    }
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.5);
      _tts.setErrorHandler((msg) {
        if (mounted) setState(() => _statusMsg = 'Sesli okuma hatası: $msg');
      });
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'TTS başlatılamadı: $e');
    }
  }

  Future<void> _speak(String text) async {
    if (text.trim().isEmpty) return;
    try {
      await _speech.stop();
      await _tts.stop();
      final res = await _tts.speak(text);
      if (res != 1 && mounted) {
        setState(() => _statusMsg = 'Cihazda Türkçe TTS motoru yanıt vermedi.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = 'Dinle hatası: $e');
      }
    }
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }

    await _tts.stop();
    final available = await _speech.initialize(
      onError: (err) {
        if (mounted) {
          setState(() {
            _listening = false;
            _statusMsg = 'Mikrofon hatası: ${err.errorMsg}';
          });
        }
      },
      onStatus: (st) {
        if (st == 'done' || st == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
    );

    if (!available) {
      if (mounted) {
        setState(() => _statusMsg = 'Bu cihazda ses tanıma (Speech-to-Text) kullanılamıyor.');
      }
      return;
    }

    setState(() {
      _listening = true;
      _statusMsg = 'Dinleniyor (tr_TR)...';
    });

    await _speech.listen(
      localeId: 'tr_TR',
      onResult: (res) {
        _ctrl.text = res.recognizedWords;
        _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: _ctrl.text.length));
        if (res.finalResult && res.recognizedWords.trim().isNotEmpty) {
          setState(() {
            _listening = false;
            _statusMsg = null;
          });
          _send(res.recognizedWords);
        }
      },
    );
  }

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .trim();
  }

  Future<void> _send(String prompt) async {
    final q = prompt.trim();
    if (q.isEmpty || _loading) return;
    setState(() {
      _msgs.add(_ChatMsg(isUser: true, text: q, spoken: q));
      _loading = true;
      _statusMsg = null;
    });
    _ctrl.clear();

    try {
      final resp = await widget.client.asistanSor(widget.session, q, sesliMod: _ttsEnabled);
      final rawHtml = (resp['cevap'] ?? resp['data']?['cevap'] ?? 'Yanıt alınamadı.').toString();
      final spoken = (resp['sesli_metin'] ?? _stripHtml(rawHtml)).toString();
      final cleanText = _stripHtml(rawHtml);

      setState(() {
        _msgs.add(_ChatMsg(isUser: false, text: cleanText, spoken: spoken));
      });
      if (_ttsEnabled) {
        await _speak(spoken);
      }
    } catch (e) {
      setState(() {
        _msgs.add(_ChatMsg(isUser: false, text: 'Hata: $e', spoken: 'Asistan hatası oluştu.'));
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const chips = [
      'Çiftlik özetimi göster',
      'Kuluçka raporu ver',
      'Siparişlerimi göster',
      'Pazaryerinde ilan ara',
    ];
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.smart_toy, color: Color(0xFF15803D)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Goose AI Asistan', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              IconButton(
                icon: Icon(_ttsEnabled ? Icons.volume_up : Icons.volume_off),
                tooltip: 'Otomatik Sesli Yanıt',
                onPressed: () async {
                  setState(() => _ttsEnabled = !_ttsEnabled);
                  if (!_ttsEnabled) await _tts.stop();
                },
              ),
            ],
          ),
        ),
        if (_statusMsg != null)
          Container(
            width: double.infinity,
            color: const Color(0xFFFEF3C7),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(_statusMsg!, style: const TextStyle(fontSize: 12)),
          ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemCount: chips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              label: Text(chips[i], style: const TextStyle(fontSize: 12)),
              onPressed: () => _send(chips[i]),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _msgs.length,
            itemBuilder: (_, i) {
              final m = _msgs[i];
              return Align(
                alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  constraints: const BoxConstraints(maxWidth: 340),
                  decoration: BoxDecoration(
                    color: m.isUser ? const Color(0xFF15803D) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: m.isUser ? null : Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.text,
                        style: TextStyle(color: m.isUser ? Colors.white : Colors.black87),
                      ),
                      if (!m.isUser)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _speak(m.spoken),
                            icon: const Icon(Icons.play_arrow, size: 16),
                            label: const Text('Dinle', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton.filledTonal(
                  onPressed: _loading ? null : _toggleListen,
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                  tooltip: 'Sesli Komut',
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                      hintText: 'Komut yazın veya mikrofona basın...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loading ? null : () => _send(_ctrl.text),
                  child: const Text('Gönder'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatMsg {
  final bool isUser;
  final String text;
  final String spoken;
  const _ChatMsg({required this.isUser, required this.text, required this.spoken});
}
