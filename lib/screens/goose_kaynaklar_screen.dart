import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GooseKaynaklarScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final void Function(String prompt)? onAskAi;

  const GooseKaynaklarScreen({
    super.key,
    required this.session,
    required this.client,
    this.onAskAi,
  });

  @override
  State<GooseKaynaklarScreen> createState() => _GooseKaynaklarScreenState();
}

class _GooseKaynaklarScreenState extends State<GooseKaynaklarScreen> {
  final TextEditingController _qCtrl = TextEditingController();
  List<dynamic> _kaynaklar = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.client.kaynaklarGetir(widget.session, q: _qCtrl.text.trim());
      setState(() => _kaynaklar = list);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openDetail(Map<String, dynamic> k) {
    final baslik = (k['baslik'] ?? 'Kaynak').toString();
    final icerik = (k['icerik'] ?? '').toString();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, ctrl) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(baslik, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  controller: ctrl,
                  child: Text(icerik.isEmpty ? 'İçerik metni bulunmuyor.' : icerik),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onAskAi?.call('$baslik hakkında özet bilgi ver');
                  },
                  icon: const Icon(Icons.smart_toy),
                  label: const Text('Yapay Zeka ile Görüş'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: const InputDecoration(
                    hintText: 'Kaynak başlığı, yazar veya içerik ara...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _load, child: const Text('Ara')),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _kaynaklar.isEmpty
                ? const Center(child: Text('Yayınlanan kaynak bulunamadı.'))
                : ListView.builder(
                    itemCount: _kaynaklar.length,
                    itemBuilder: (_, i) {
                      final k = _kaynaklar[i] as Map<String, dynamic>;
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: ListTile(
                          title: Text((k['baslik'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${k['tur'] ?? 'Metin'} • ${k['yazar'] ?? '-'} • ${k['boyut_etiket'] ?? ''}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _openDetail(k),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
