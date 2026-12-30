import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GooseCiftligimScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final String initialModul;

  const GooseCiftligimScreen({
    super.key,
    required this.session,
    required this.client,
    this.initialModul = 'suru',
  });

  @override
  State<GooseCiftligimScreen> createState() => _GooseCiftligimScreenState();
}

class _GooseCiftligimScreenState extends State<GooseCiftligimScreen> {
  late String _modul;
  List<dynamic> _kayitlar = [];
  bool _loading = true;
  String? _error;

  static const _moduller = [
    ('suru', 'Sürü & Yem'),
    ('yem_stok', 'Yem Stoku'),
    ('asi', 'Aşı Takibi'),
    ('kulucka', 'Kuluçka'),
    ('rapor', 'Rapor Merkezi'),
  ];

  @override
  void initState() {
    super.initState();
    _modul = widget.initialModul;
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await widget.client.ciftlikModulGetir(widget.session, _modul);
      setState(() => _kayitlar = list);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _suruEkleDialog() async {
    final adCtrl = TextEditingController();
    final irkCtrl = TextEditingController(text: '1. Kümes');
    final sayiCtrl = TextEditingController(text: '50');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Yeni Damızlık Grubu / Sürü Ekle'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: adCtrl, decoration: const InputDecoration(labelText: 'Grup / Sürü Adı')),
          TextField(controller: irkCtrl, decoration: const InputDecoration(labelText: 'Irk / Kümes')),
          TextField(controller: sayiCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Mevcut Sayı')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok == true && adCtrl.text.trim().isNotEmpty) {
      await widget.client.ciftlikModulKaydet(widget.session, {
        'islem': 'suru_ekle',
        'ad': adCtrl.text.trim(),
        'irk': irkCtrl.text.trim(),
        'mevcut_sayi': int.tryParse(sayiCtrl.text.trim()) ?? 0,
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            children: _moduller.map((m) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(m.$2),
                selected: _modul == m.$1,
                onSelected: (_) { setState(() => _modul = m.$1); _load(); },
              ),
            )).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Expanded(child: Text('Çiftliğim Modülü', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
              FilledButton.icon(onPressed: _suruEkleDialog, icon: const Icon(Icons.add, size: 18), label: const Text('Sürü Ekle')),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Padding(padding: const EdgeInsets.all(10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _kayitlar.isEmpty
                ? const Center(child: Text('Bu modülde kayıt bulunamadı.'))
                : ListView.builder(
                    itemCount: _kayitlar.length,
                    itemBuilder: (_, i) {
                      final r = _kayitlar[i] as Map<String, dynamic>;
                      final title = (r['ad'] ?? r['parti_kodu'] ?? r['tarih'] ?? 'Kayıt').toString();
                      final sub = r.entries.where((e) => e.key != 'id').map((e) => '${e.key}: ${e.value}').join(' • ');
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        child: ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis)),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
