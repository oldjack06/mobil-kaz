import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GoosePazaryeriScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  const GoosePazaryeriScreen({super.key, required this.session, required this.client});

  @override
  State<GoosePazaryeriScreen> createState() => _GoosePazaryeriScreenState();
}

class _GoosePazaryeriScreenState extends State<GoosePazaryeriScreen> {
  final _qCtrl = TextEditingController();
  String _gorunum = 'ilanlar';
  List<dynamic> _ilanlar = [];
  List<dynamic> _siparisler = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.client.pazaryeriGetir(widget.session, q: _qCtrl.text.trim());
      setState(() {
        _ilanlar = (data['ilanlar'] as List<dynamic>? ?? []);
        _siparisler = (data['siparisler'] as List<dynamic>? ?? []);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _ilanDetayAc(Map<String, dynamic> it) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text((it['baslik'] ?? 'Ilan').toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Fiyat: ${it['birim_fiyat'] ?? '0'} ₺ / ${it['birim'] ?? 'Adet'} • Stok: ${it['stok_miktari'] ?? '-'}'),
            const SizedBox(height: 8),
            Text((it['aciklama'] ?? '').toString()),
          ],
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
              Expanded(child: TextField(controller: _qCtrl, decoration: const InputDecoration(hintText: 'Ilan ara...', isDense: true, border: OutlineInputBorder()))),
              const SizedBox(width: 8),
              FilledButton(onPressed: _load, child: const Text('Ara')),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            ChoiceChip(label: const Text('Pazaryeri Ilanlari'), selected: _gorunum == 'ilanlar', onSelected: (_) => setState(() => _gorunum = 'ilanlar')),
            ChoiceChip(label: const Text('Siparisler'), selected: _gorunum == 'siparisler', onSelected: (_) => setState(() => _gorunum = 'siparisler')),
            ChoiceChip(label: const Text('Ilan Yonetimi'), selected: _gorunum == 'yonetim', onSelected: (_) => setState(() => _gorunum = 'yonetim')),
          ],
        ),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child: _gorunum == 'siparisler'
              ? ListView.builder(
                  itemCount: _siparisler.length,
                  itemBuilder: (_, i) {
                    final sp = _siparisler[i] as Map<String, dynamic>;
                    return ListTile(title: Text((sp['urun_baslik'] ?? 'Siparis').toString()), subtitle: Text('${sp['siparis_no'] ?? ''} • ${sp['durum'] ?? ''}'));
                  },
                )
              : ListView.builder(
                  itemCount: _ilanlar.length,
                  itemBuilder: (_, i) {
                    final it = _ilanlar[i] as Map<String, dynamic>;
                    return ListTile(
                      title: Text((it['baslik'] ?? 'Ilan').toString()),
                      subtitle: Text('${it['teslimat_bolgesi'] ?? ''} • Stok: ${it['stok_miktari'] ?? '-'}'),
                      trailing: Text('${it['birim_fiyat'] ?? '0'} ₺'),
                      onTap: () => _ilanDetayAc(it),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
