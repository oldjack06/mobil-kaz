import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GooseCrmScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final String initialBolum;

  const GooseCrmScreen({
    super.key,
    required this.session,
    required this.client,
    this.initialBolum = 'cari_liste',
  });

  @override
  State<GooseCrmScreen> createState() => _GooseCrmScreenState();
}

class _GooseCrmScreenState extends State<GooseCrmScreen> {
  late String _bolum;
  List<dynamic> _kayitlar = [];
  bool _loading = true;
  String? _error;

  static const _bolumler = [
    ('cari_liste', 'CRM Müşteriler'),
    ('faturalar', 'Fatura & Satış'),
    ('kasa_banka', 'Kasa & Banka'),
    ('cek_vadeli', 'Çek / Vadeli'),
  ];

  @override
  void initState() {
    super.initState();
    _bolum = widget.initialBolum;
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await widget.client.crmMuhasebeGetir(widget.session, bolum: _bolum);
      setState(() => _kayitlar = (data['kayitlar'] as List<dynamic>? ?? []));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cariDetayAc(Map<String, dynamic> m) async {
    final id = (m['id'] as num?)?.toInt() ?? 0;
    Map<String, dynamic> detay = {'ozet': {}};
    if (id > 0) {
      try { detay = await widget.client.crmMuhasebeGetir(widget.session, bolum: 'cari_detay', cariId: id); } catch (_) {}
    }
    final ozet = (detay['ozet'] as Map<String, dynamic>? ?? {});
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DefaultTabController(
        length: 4,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.78,
          child: Column(
            children: [
              ListTile(
                title: Text('${m['unvan'] ?? m['ad_soyad'] ?? 'Cari Kart'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Telefon: ${m['telefon'] ?? '-'} • Şehir: ${m['sehir'] ?? '-'}'),
              ),
              const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Finansal Durum'),
                  Tab(text: 'Ön Siparişler'),
                  Tab(text: 'Görüşme & Not'),
                  Tab(text: 'Bilgiler'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      padding: const EdgeInsets.all(12),
                      childAspectRatio: 1.8,
                      children: [
                        _Box('Toplam Satış', '${ozet['toplam_satis'] ?? '0,00'} ₺'),
                        _Box('Toplam Borç', '${ozet['toplam_borc'] ?? '0,00'} ₺'),
                        _Box('Toplam Tahsilat', '${ozet['toplam_tahsilat'] ?? '0,00'} ₺'),
                        _Box('Güncel Bakiye', '${ozet['guncel_bakiye'] ?? '0,00'} ₺'),
                      ],
                    ),
                    const Center(child: Text('Bu cariye ait ön sipariş kaydı yok.')),
                    const Center(child: Text('CRM görüşme ve not kayıtları burada listelenir.')),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Tür: ${m['tur'] ?? '-'}
E-posta: ${m['eposta'] ?? '-'}
Adres: ${m['adres'] ?? '-'}'),
                    ),
                  ],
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
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            children: _bolumler.map((b) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(b.$2),
                selected: _bolum == b.$1,
                onSelected: (_) { setState(() => _bolum = b.$1); _load(); },
              ),
            )).toList(),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Padding(padding: const EdgeInsets.all(10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _kayitlar.isEmpty
                ? const Center(child: Text('Kayıt bulunamadı.'))
                : ListView.builder(
                    itemCount: _kayitlar.length,
                    itemBuilder: (_, i) {
                      final m = _kayitlar[i] as Map<String, dynamic>;
                      final title = (m['unvan'] ?? m['ad_soyad'] ?? m['ad'] ?? m['fatura_no'] ?? 'Kayıt').toString();
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        child: ListTile(
                          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${m['telefon'] ?? m['durum'] ?? ''}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _cariDetayAc(m),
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

class _Box extends StatelessWidget {
  final String label, val;
  const _Box(this.label, this.val);
  @override
  Widget build(BuildContext context) {
    return Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      const SizedBox(height: 4),
      Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
    ])));
  }
}
