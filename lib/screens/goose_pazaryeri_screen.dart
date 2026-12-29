import 'package:material_ui/material_ui.dart';
import '../services/goose_api_client.dart';

class GoosePazaryeriScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;

  const GoosePazaryeriScreen({super.key, required this.session, required this.client});

  @override
  State<GoosePazaryeriScreen> createState() => _GoosePazaryeriScreenState();
}

class _GoosePazaryeriScreenState extends State<GoosePazaryeriScreen> {
  final TextEditingController _qCtrl = TextEditingController();
  List<dynamic> _ilanlar = [];
  List<dynamic> _siparisler = [];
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
      final data = await widget.client.pazaryeriGetir(widget.session, q: _qCtrl.text.trim());
      setState(() {
        _ilanlar = (data['ilanlar'] as List<dynamic>? ?? []);
        _siparisler = (data['siparisler'] as List<dynamic>? ?? []);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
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
                      hintText: 'İlan, ırk veya bölge ara...',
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
          const TabBar(
            tabs: [
              Tab(text: 'İlanlar'),
              Tab(text: 'Siparişlerim'),
            ],
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          Expanded(
            child: TabBarView(
              children: [
                RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _ilanlar.length,
                    itemBuilder: (_, i) {
                      final it = _ilanlar[i] as Map<String, dynamic>;
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: ListTile(
                          title: Text((it['baslik'] ?? 'İlan').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${it['ilan_no'] ?? ''} • Stok: ${it['stok_miktari'] ?? '-'} • ${it['teslimat_bolgesi'] ?? ''}'),
                          trailing: Text('${it['birim_fiyat'] ?? '0'} ₺ / ${it['birim'] ?? 'Adet'}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
                        ),
                      );
                    },
                  ),
                ),
                RefreshIndicator(
                  onRefresh: _load,
                  child: _siparisler.isEmpty
                      ? const Center(child: Text('Henüz sipariş bulunmuyor.'))
                      : ListView.builder(
                          itemCount: _siparisler.length,
                          itemBuilder: (_, i) {
                            final sp = _siparisler[i] as Map<String, dynamic>;
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              child: ListTile(
                                title: Text((sp['urun_baslik'] ?? sp['urun_adi'] ?? 'Sipariş').toString()),
                                subtitle: Text('${sp['siparis_no'] ?? ''} • Durum: ${sp['durum'] ?? '-'}'),
                                trailing: Text('${sp['toplam_tutar'] ?? sp['tutar'] ?? '0'} ₺'),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
