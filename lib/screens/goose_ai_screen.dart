import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/goose_api_client.dart';

class GooseAiScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;

  const GooseAiScreen({super.key, required this.session, required this.client});

  @override
  State<GooseAiScreen> createState() => _GooseAiScreenState();
}

class _GooseAiScreenState extends State<GooseAiScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final FlutterTts _tts = FlutterTts();
  final List<_ChatMsg> _msgs = [
    const _ChatMsg(
      isUser: false,
      text: 'Merhaba! Çiftlik özeti, kuluçka raporu, siparişler, pazaryeri veya CRM için soru sorabilirsin.',
      spoken: 'Merhaba! Çiftlik özeti, kuluçka raporu, siparişler, pazaryeri veya CRM için soru sorabilirsin.',
    ),
  ];
  bool _loading = false;
  bool _ttsEnabled = true;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.5);
    } catch (_) {}
  }

  Future<void> _speak(String text) async {
    if (!_ttsEnabled || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '
')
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
      await _speak(spoken);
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
                tooltip: 'Sesli Yanıt',
                onPressed: () async {
                  setState(() => _ttsEnabled = !_ttsEnabled);
                  if (!_ttsEnabled) await _tts.stop();
                },
              ),
            ],
          ),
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
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                      hintText: 'Komut veya soru yazın...',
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
