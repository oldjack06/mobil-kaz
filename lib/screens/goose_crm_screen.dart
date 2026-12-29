import 'package:material_ui/material_ui.dart';
import '../services/goose_api_client.dart';

class GooseCrmScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;

  const GooseCrmScreen({super.key, required this.session, required this.client});

  @override
  State<GooseCrmScreen> createState() => _GooseCrmScreenState();
}

class _GooseCrmScreenState extends State<GooseCrmScreen> {
  List<dynamic> _musteriler = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await widget.client.crmMusterilerGetir(widget.session);
      setState(() => _musteriler = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showAddDialog() async {
    final ad = TextEditingController();
    final tel = TextEditingController();
    final sehir = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Yeni Müşteri / Cari'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: ad, decoration: const InputDecoration(labelText: 'Ad Soyad / Firma *')),
            TextField(controller: tel, decoration: const InputDecoration(labelText: 'Telefon')),
            TextField(controller: sehir, decoration: const InputDecoration(labelText: 'Şehir')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok == true && ad.text.trim().isNotEmpty) {
      await widget.client.crmMusteriEkle(widget.session, {
        'ad_soyad': ad.text.trim(),
        'telefon': tel.text.trim(),
        'sehir': sehir.text.trim(),
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.person_add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                itemCount: _musteriler.length,
                itemBuilder: (_, i) {
                  final m = _musteriler[i] as Map<String, dynamic>;
                  final bakiye = (m['guncel_bakiye'] ?? '0').toString();
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: ListTile(
                      title: Text((m['ad_soyad'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${m['cari_kodu'] ?? ''} • ${m['sehir'] ?? '-'} • ${m['telefon'] ?? '-'}'),
                      trailing: Text('$bakiye ₺', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
