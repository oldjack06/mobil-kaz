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
  List> _kayitlar = >[];
  List> _suruListesi = >[];
  final List> _makineler = >[
    <String, dynamic>{
      'ad': 'Kuluçka Makinesi #1',
      'kapasite': 300,
      'tip': 'Gelişim + Çıkım',
      'durum': 'Aktif',
    },
  ];
  bool _loading = true;
  String? _error;

  static const List<List<String>> _moduller = <List<String>>[
    <String>['suru', 'Sürü & Yem'],
    <String>['yem_stok', 'Yem Stoku'],
    <String>['asi', 'Aşı Takibi'],
    <String>['rasyon', 'Rasyon Rehberi'],
    <String>['kulucka', 'Kuluçka'],
    <String>['rapor', 'Rapor Merkezi'],
  ];

  static const List<String> _kuluckaAsamalari = <String>[
    '1. Toplama & Seçim',
    '2. Ön Isıtma & Dezenfeksiyon',
    '3. Gelişim (1-24. Gün)',
    '4. Döl Kontrolü (Işık)',
    '5. Çıkım Viyolu (25-30. Gün)',
    '6. Civciv Kurutma & Kabul',
  ];

  @override
  void initState() {
    super.initState();
    _modul = widget.initialModul;
    _load();
  }

  List> _asMapList(List<dynamic> raw) {
    final out = >[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        out.add(item);
      } else if (item is Map) {
        out.add(item.map((k, v) => MapEntry(k.toString(), v)));
      }
    }
    return out;
  }

  int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString().replaceAll(',', '.') ?? '') ?? 0.0;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final apiModul = _modul == 'rasyon' ? 'suru' : _modul;
      final list = await widget.client.ciftlikModulGetir(widget.session, apiModul);
      final parsed = _asMapList(list);
      if (apiModul == 'suru') {
        _suruListesi = parsed;
      } else if (_suruListesi.isEmpty) {
        try {
          final suruler = await widget.client.ciftlikModulGetir(widget.session, 'suru');
          _suruListesi = _asMapList(suruler);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() => _kayitlar = parsed);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _suruEkleDialog() async {
    final adCtrl = TextEditingController();
    final irkCtrl = TextEditingController(text: 'Mamut');
    final sayiCtrl = TextEditingController(text: '50');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni Damızlık Grubu / Sürü Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: adCtrl, decoration: const InputDecoration(labelText: 'Grup / Sürü Adı')),
            TextField(controller: irkCtrl, decoration: const InputDecoration(labelText: 'Irk / Kümes')),
            TextField(
              controller: sayiCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Başlangıç / Mevcut Sayı'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok == true && adCtrl.text.trim().isNotEmpty) {
      await widget.client.ciftlikModulKaydet(widget.session, <String, dynamic>{
        'islem': 'suru_ekle',
        'ad': adCtrl.text.trim(),
        'irk': irkCtrl.text.trim(),
        'mevcut_sayi': _toInt(sayiCtrl.text.trim()),
      });
      await _load();
    }
  }

  Future<void> _gunlukVeriDialog() async {
    int? seciliSuruId = _suruListesi.isNotEmpty ? _toInt(_suruListesi.first['id']) : null;
    final yumCtrl = TextEditingController(text: '0');
    final yemCtrl = TextEditingController(text: '0');
    final fireCtrl = TextEditingController(text: '0');
    final notCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setLocal) => AlertDialog(
          title: const Text('Günlük Yumurta, Yem & Fire Girişi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_suruListesi.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: seciliSuruId,
                    decoration: const InputDecoration(labelText: 'Sürü / Grup'),
                    items: _suruListesi
                        .map(
                          (s) => DropdownMenuItem<int>(
                            value: _toInt(s['id']),
                            child: Text('${s['suru_adi'] ?? s['ad'] ?? 'Sürü'} (${_toInt(s['mevcut_sayi'])} baş)'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setLocal(() => seciliSuruId = v),
                  ),
                TextField(controller: yumCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Yumurta (Adet)')),
                TextField(controller: yemCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Yem (kg)')),
                TextField(controller: fireCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fire / Ölüm')),
                TextField(controller: notCtrl, decoration: const InputDecoration(labelText: 'Not / Takviye')),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(innerCtx, false), child: const Text('İptal')),
            FilledButton(onPressed: () => Navigator.pop(innerCtx, true), child: const Text('Kaydet')),
          ],
        ),
      ),
    );

    if (ok == true && (seciliSuruId ?? 0) > 0) {
      await widget.client.ciftlikModulKaydet(widget.session, <String, dynamic>{
        'islem': 'gunluk_veri_ekle',
        'suru_id': seciliSuruId,
        'yumurta_sayisi': _toInt(yumCtrl.text.trim()),
        'yem_kg': _toDouble(yemCtrl.text.trim()),
        'fire_sayisi': _toInt(fireCtrl.text.trim()),
        'notlar': notCtrl.text.trim(),
      });
      await _load();
    }
  }

  Future<void> _makineEkleDialog() async {
    final adCtrl = TextEditingController(text: 'Kuluçka Makinesi #${_makineler.length + 1}');
    final kapCtrl = TextEditingController(text: '240');
    final tipCtrl = TextEditingController(text: 'Otomatik Çevirmeli');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni Kuluçka Makinesi Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(controller: adCtrl, decoration: const InputDecoration(labelText: 'Makine Adı')),
            TextField(controller: kapCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kapasite (Yumurta)')),
            TextField(controller: tipCtrl, decoration: const InputDecoration(labelText: 'Tip')),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ekle')),
        ],
      ),
    );
    if (ok == true && adCtrl.text.trim().isNotEmpty) {
      setState(() {
        _makineler.add(<String, dynamic>{
          'ad': adCtrl.text.trim(),
          'kapasite': _toInt(kapCtrl.text.trim()),
          'tip': tipCtrl.text.trim(),
          'durum': 'Hazır',
        });
      });
    }
  }

  void _asiTakvimiBilgiSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Standart Kaz Aşı & Sağlık Takvimi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('• 1–3. Gün: Elektrolit & Probiyotik destek'),
            const Text('• 14–21. Gün: Derzsy (Kaz Vebası) koruyucu uygulama'),
            const Text('• 30. Gün: Salmonelloz & iç/dış parazit kontrolü'),
            const Text('• Damızlık Öncesi: Tekrar aşılama ve sürü sağlık taraması'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Aşı takvimi taslağı sürüleriniz için hazırlandı.')),
                  );
                },
                child: const Text('Aşı Takvimi Üret'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _kuluckaDetaySheet(Map<String, dynamic> parti) {
    final aktifAsama = _toInt(parti['aktif_asama']).clamp(1, 6);
    final yum = _toInt(parti['yumurta_sayisi']);
    final mak = _toInt(parti['makineye_konulan']);
    final dol = _toInt(parti['dollu_yumurta']);
    final can = _toInt(parti['canli_civciv']);
    final sag = _toInt(parti['saglikli_civciv']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Parti: ${parti['parti_kodu'] ?? '-'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${parti['irk'] ?? ''} • Grup: ${parti['anac_grubu'] ?? '-'} • Durum: ${parti['durum'] ?? '-'}'),
            const Divider(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _ChipStat('Toplanan', '$yum'),
                _ChipStat('Makinede', '$mak'),
                _ChipStat('Döllü', '$dol'),
                _ChipStat('Canlı', '$can'),
                _ChipStat('Sağlıklı', '$sag'),
              ],
            ),
            const SizedBox(height: 14),
            const Text('6 Aşamalı Kuluçka Süreci', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...List.generate(_kuluckaAsamalari.length, (idx) {
              final stepNo = idx + 1;
              final done = stepNo <= aktifAsama;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: <Widget>[
                    Icon(
                      done ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 18,
                      color: done ? const Color(0xFF15803D) : Colors.black38,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _kuluckaAsamalari[idx],
                      style: TextStyle(fontWeight: done ? FontWeight.w600 : FontWeight.normal),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildRasyonRehberi() {
    const planlar = <List<String>>[
      <String>['0–21 Gün (Palaz Başlangıç)', '%20–22 HP', 'Ezilmiş mısır/buğday + vitamin/elektrolit + taze ince kıyım yonca.'],
      <String>['21–60 Gün (Büyütme & Mera)', '%16–18 HP', 'Tahıl/kepek karışımı + probiyotik + serbest grit & kalsiyum.'],
      <String>['Damızlık Yumurtlama Dönemi', '%16–18 HP', '13–14 sa aydınlatma + kabuk/kireçtaşı + A-D3-E takviyesi.'],
    ];
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        const Card(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              '1–60 Gün Rasyon & Takviye Rehberi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        ...planlar.map(
          (p) => Card(
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              title: Text(p[0], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(p[2]),
              trailing: Chip(label: Text(p[1])),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTable() {
    if (_kayitlar.isEmpty) {
      return const Center(child: Text('Bu modülde kayıt bulunamadı.'));
    }

    final List<String> columns;
    if (_modul == 'yem_stok') {
      columns = <String>['Kalem', 'Marka', 'Kategori', 'Miktar', 'Birim Fiyat'];
    } else if (_modul == 'asi') {
      columns = <String>['Sürü', 'Aşı / Tür', 'Tarih', 'Durum'];
    } else if (_modul == 'kulucka') {
      columns = <String>['Parti', 'Irk/Kümes', 'Yumurta', 'Döllü', 'Sağlıklı', 'Aşama'];
    } else if (_modul == 'rapor') {
      columns = <String>['Tarih', 'Yumurta', 'Yem (kg)', 'Fire'];
    } else {
      columns = <String>['Sürü Adı', 'Irk', 'Mevcut', 'Dişi', 'Erkek', 'Alış'];
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFFDCFCE7)),
          columns: columns.map((c) => DataColumn(label: Text(c, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
          rows: _kayitlar.map((r) {
            final List<DataCell> cells;
            if (_modul == 'yem_stok') {
              cells = <DataCell>[
                DataCell(Text((r['ad'] ?? '').toString())),
                DataCell(Text((r['marka'] ?? '-').toString())),
                DataCell(Text((r['kategori'] ?? '-').toString())),
                DataCell(Text('${r['miktar_kg'] ?? 0} ${r['birim'] ?? 'kg'}')),
                DataCell(Text('${r['birim_fiyat'] ?? '-'} ₺')),
              ];
            } else if (_modul == 'asi') {
              cells = <DataCell>[
                DataCell(Text((r['suru_adi'] ?? '-').toString())),
                DataCell(Text((r['asi_adi'] ?? r['uygulama_turu'] ?? '-').toString())),
                DataCell(Text((r['tarih'] ?? '-').toString())),
                DataCell(Text((r['durum'] ?? '-').toString())),
              ];
            } else if (_modul == 'kulucka') {
              cells = <DataCell>[
                DataCell(Text((r['parti_kodu'] ?? '-').toString())),
                DataCell(Text((r['irk'] ?? '-').toString())),
                DataCell(Text('${r['yumurta_sayisi'] ?? 0}')),
                DataCell(Text('${r['dollu_yumurta'] ?? 0}')),
                DataCell(Text('${r['saglikli_civciv'] ?? 0}')),
                DataCell(Text('${r['aktif_asama'] ?? 1}/6')),
              ];
            } else if (_modul == 'rapor') {
              cells = <DataCell>[
                DataCell(Text((r['tarih'] ?? '-').toString())),
                DataCell(Text('${r['yumurta'] ?? 0}')),
                DataCell(Text('${r['yem_kg'] ?? 0}')),
                DataCell(Text('${r['fire'] ?? 0}')),
              ];
            } else {
              cells = <DataCell>[
                DataCell(Text((r['suru_adi'] ?? r['ad'] ?? '-').toString())),
                DataCell(Text((r['irk'] ?? '-').toString())),
                DataCell(Text('${r['mevcut_sayi'] ?? 0}')),
                DataCell(Text('${r['disi_sayisi'] ?? '-'}')),
                DataCell(Text('${r['erkek_sayisi'] ?? '-'}')),
                DataCell(Text((r['alis_tarihi'] ?? '-').toString())),
              ];
            }
            return DataRow(
              onSelectChanged: _modul == 'kulucka' ? (_) => _kuluckaDetaySheet(r) : null,
              cells: cells,
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final toplamKayit = _kayitlar.length;
    return Column(
      children: <Widget>[
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            children: _moduller
                .map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(m[1]),
                      selected: _modul == m[0],
                      onSelected: (_) {
                        setState(() => _modul = m[0]);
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
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text('Kayıt: $toplamKayit', style: const TextStyle(fontWeight: FontWeight.bold)),
              FilledButton.icon(
                onPressed: _suruEkleDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Sürü Ekle'),
              ),
              OutlinedButton.icon(
                onPressed: _gunlukVeriDialog,
                icon: const Icon(Icons.edit_note, size: 18),
                label: const Text('Günlük Veri'),
              ),
              if (_modul == 'asi')
                OutlinedButton.icon(
                  onPressed: _asiTakvimiBilgiSheet,
                  icon: const Icon(Icons.vaccines, size: 18),
                  label: const Text('Aşı Takvimi Üret'),
                ),
              if (_modul == 'kulucka')
                OutlinedButton.icon(
                  onPressed: _makineEkleDialog,
                  icon: const Icon(Icons.precision_manufacturing, size: 18),
                  label: const Text('Yeni Makine'),
                ),
            ],
          ),
        ),
        if (_modul == 'kulucka')
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: _makineler.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final mk = _makineler[i];
                return Chip(
                  avatar: const Icon(Icons.egg_alt, size: 18),
                  label: Text('${mk['ad']} • ${mk['kapasite']} yum. (${mk['durum']})'),
                );
              },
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
            child: _modul == 'rasyon' ? _buildRasyonRehberi() : _buildDataTable(),
          ),
        ),
      ],
    );
  }
}

class _ChipStat extends StatelessWidget {
  final String label;
  final String value;
  const _ChipStat(this.label, this.value);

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
        children: <Widget>[
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }
}