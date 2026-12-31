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
  Map<String, dynamic>? _cariDetay;
  int? _seciliCariId;
  bool _loading = true;
  String? _error;

  static const List<(String, String)> _bolumler = [
    ('dashboard', '1. Muhasebe Dashboard'),
    ('cari_liste', '2. Cari Hesap Yönetimi'),
    ('hareketler', '3. Cari Hesap Hareketleri'),
    ('tahsilat', '4. Tahsilat İşlemleri'),
    ('odeme', '5. Ödeme İşlemleri'),
    ('faturalar', '6. Fatura ve Satış Kayıtları'),
    ('kasa', '7. Kasa Yönetimi'),
    ('banka', '8. Banka Yönetimi'),
    ('ceksenet', '9. Çek / Senet Takibi'),
    ('vadeli', '10. Vadeli Ödeme Takibi'),
    ('raporlar', '11. Finansal Raporlar'),
  ];

  @override
  void initState() {
    super.initState();
    _bolum = _normalizeBolum(widget.initialBolum);
    _load();
  }

  String _normalizeBolum(String raw) {
    switch (raw) {
      case 'kasa_banka':
        return 'kasa';
      case 'cek_vadeli':
        return 'ceksenet';
      default:
        return raw;
    }
  }

  String _apiBolum(String bolum) {
    switch (bolum) {
      case 'dashboard':
      case 'hareketler':
      case 'tahsilat':
      case 'odeme':
      case 'raporlar':
        return 'cari_liste';
      case 'kasa':
      case 'banka':
        return 'kasa_banka';
      case 'ceksenet':
      case 'vadeli':
        return 'cek_vadeli';
      default:
        return bolum;
    }
  }

  double _toDouble(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString().replaceAll(',', '.') ?? '') ?? 0.0;
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.client.crmBolumGetir(widget.session, _apiBolum(_bolum));
      if (!mounted) return;
      setState(() => _kayitlar = list);
      if (_seciliCariId != null) {
        await _cariDetayAc(_seciliCariId!, sessiz: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cariDetayAc(int cariId, {bool sessiz = false}) async {
    if (!sessiz) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final detay = await widget.client.crmCariDetayGetir(widget.session, cariId);
      if (!mounted) return;
      setState(() {
        _seciliCariId = cariId;
        _cariDetay = detay;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (!sessiz && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _islemSheetAc(String tur) async {
    final cariIdCtrl = TextEditingController(text: (_seciliCariId ?? 1).toString());
    final baslikCtrl = TextEditingController();
    final tutarCtrl = TextEditingController(text: '0');
    final kaporaCtrl = TextEditingController(text: '0');
    final notCtrl = TextEditingController();

    final kaydedilsin = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _islemBasligi(tur),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: cariIdCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cari ID', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: baslikCtrl,
              decoration: const InputDecoration(labelText: 'Konu / Ürün / Açıklama', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: tutarCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Tutar (₺)', border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                if (tur == 'rezervasyon') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: kaporaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Kapora (₺)', border: OutlineInputBorder(), isDense: true),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: notCtrl,
              decoration: const InputDecoration(labelText: 'Not', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );

    if (kaydedilsin != true) return;

    final payload = <String, dynamic>{
      'islem': tur,
      'musteri_id': _toInt(cariIdCtrl.text.trim()),
      'baslik': baslikCtrl.text.trim(),
      'tutar': _toDouble(tutarCtrl.text.trim()),
      'kapora_tutari': _toDouble(kaporaCtrl.text.trim()),
      'notlar': notCtrl.text.trim(),
    };

    try {
      await widget.client.crmIslemKaydet(widget.session, payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CRM/Muhasebe kaydı gönderildi.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kayıt başarısız: ${e.toString().replaceFirst('Exception: ', '')}')),
      );
    }
  }

  String _islemBasligi(String tur) {
    switch (tur) {
      case 'gorusme':
        return 'Yeni Görüşme Kaydı';
      case 'satis':
        return 'Yeni Satış / Fatura';
      case 'tahsilat':
        return 'Tahsilat İşlemi';
      case 'rezervasyon':
        return 'Sipariş Rezervasyonu';
      default:
        return 'CRM İşlemi';
    }
  }

  Widget _buildDetayPaneli() {
    final detay = _cariDetay;
    if (detay == null) return const SizedBox.shrink();

    final cari = (detay['cari'] as Map<String, dynamic>? ?? {});
    final ozet = (detay['ozet'] as Map<String, dynamic>? ?? {});
    final hareketler = (detay['hareketler'] as List<dynamic>? ?? []);
    final siparisler = (detay['on_siparisler'] as List<dynamic>? ?? []);

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${cari['cari_kodu'] ?? ''} • ${cari['ad_soyad'] ?? 'Cari'}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _seciliCariId = null;
                    _cariDetay = null;
                  }),
                  child: const Text('Kapat'),
                ),
              ],
            ),
            Text('${cari['musteri_turu'] ?? '-'} • ${cari['telefon'] ?? '-'}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _MiniKpi('Satış', '${_toDouble(ozet['toplam_satis']).toStringAsFixed(0)} ₺'),
                _MiniKpi('Tahsilat', '${_toDouble(ozet['toplam_tahsilat']).toStringAsFixed(0)} ₺'),
                _MiniKpi('Bakiye', '${_toDouble(ozet['guncel_bakiye']).toStringAsFixed(0)} ₺'),
                _MiniKpi('Vadesi Geçmiş', '${_toDouble(ozet['vadesi_gecmis']).toStringAsFixed(0)} ₺'),
              ],
            ),
            const SizedBox(height: 10),
            Text('Ön Siparişler (${siparisler.length}) • Hareketler (${hareketler.length})',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
            ...siparisler.take(3).map((s) {
              final m = s as Map<String, dynamic>;
              return Text(
                '• ${m['rezervasyon_no'] ?? ''} ${m['urun_adi'] ?? ''} (${m['miktar'] ?? 0} ${m['birim'] ?? ''} • ${m['durum'] ?? ''})',
                style: const TextStyle(fontSize: 12),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _kayitlar.whereType<Map<String, dynamic>>().toList();

    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            children: _bolumler
                .map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(b.$2),
                      selected: _bolum == b.$1,
                      onSelected: (_) {
                        setState(() => _bolum = b.$1);
                        _load();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              FilledButton.icon(
                onPressed: () => _islemSheetAc('gorusme'),
                icon: const Icon(Icons.forum, size: 16),
                label: const Text('Görüşme'),
              ),
              OutlinedButton.icon(
                onPressed: () => _islemSheetAc('satis'),
                icon: const Icon(Icons.receipt_long, size: 16),
                label: const Text('Satış'),
              ),
              OutlinedButton.icon(
                onPressed: () => _islemSheetAc('tahsilat'),
                icon: const Icon(Icons.payments, size: 16),
                label: const Text('Tahsilat'),
              ),
              OutlinedButton.icon(
                onPressed: () => _islemSheetAc('rezervasyon'),
                icon: const Icon(Icons.event_available, size: 16),
                label: const Text('Rezervasyon'),
              ),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              children: [
                if (_cariDetay != null) _buildDetayPaneli(),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Bu bölümde kayıt bulunamadı.')),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(12),
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(const Color(0xFFDCFCE7)),
                      columns: const [
                        DataColumn(label: Text('Kod / No')),
                        DataColumn(label: Text('Ad / Unvan')),
                        DataColumn(label: Text('Tür / Durum')),
                        DataColumn(label: Text('Telefon / Tutar')),
                        DataColumn(label: Text('Detay')),
                      ],
                      rows: rows.map((r) {
                        final id = _toInt(r['id']);
                        final kod = (r['cari_kodu'] ?? r['fatura_no'] ?? r['evrak_no'] ?? id).toString();
                        final ad = (r['ad_soyad'] ?? r['cari_adi'] ?? r['ad'] ?? '-').toString();
                        final tur = (r['musteri_turu'] ?? r['durum'] ?? r['tur'] ?? '-').toString();
                        final telOrTutar = (r['telefon'] ?? r['tutar'] ?? r['bakiye'] ?? '-').toString();
                        final isCari = r.containsKey('cari_kodu') || r.containsKey('ad_soyad');
                        return DataRow(
                          cells: [
                            DataCell(Text(kod)),
                            DataCell(Text(ad)),
                            DataCell(Text(tur)),
                            DataCell(Text(telOrTutar)),
                            DataCell(
                              isCari
                                  ? TextButton(onPressed: () => _cariDetayAc(id), child: const Text('Aç'))
                                  : const Text('-'),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniKpi extends StatelessWidget {
  final String label, value;
  const _MiniKpi(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}