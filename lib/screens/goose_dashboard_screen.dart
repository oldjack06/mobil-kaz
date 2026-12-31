import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GooseDashboardScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final void Function(int tabIndex, {String? ciftlikModul})? onNavigateTab;
  final void Function(String)? onAskAi;
  final VoidCallback? onOpenCrm;
  final VoidCallback? onOpenPazaryeri;

  const GooseDashboardScreen({
    super.key,
    required this.session,
    required this.client,
    this.onNavigateTab,
    this.onAskAi,
    this.onOpenCrm,
    this.onOpenPazaryeri,
  });

  @override
  State<GooseDashboardScreen> createState() => _GooseDashboardScreenState();
}

class _GooseDashboardScreenState extends State<GooseDashboardScreen> {
  String _periyot = 'hafta';
  String _takvimModu = 'takvim';
  String _danismanFiltre = 'tumu';
  int _ayOfset = 0;
  int _selectedDay = 0;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _periyotApiValue() {
    if (_periyot == 'ay') return 'ay';
    if (_periyot == 'yil') return 'yil';
    return 'hafta';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.client.dashboardGetir(
        widget.session,
        periyot: _periyotApiValue(),
      );
      final takvim = (d['iklim_takvim'] as List<dynamic>? ?? []);
      final now = DateTime.now();
      final todayStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      int idx = takvim.indexWhere(
        (e) => (e is Map ? e['tarih']?.toString() : '') == todayStr,
      );
      if (idx < 0 && takvim.isNotEmpty) {
        idx = takvim.length > 3 ? 3 : 0;
      }
      if (!mounted) return;
      setState(() {
        _data = d;
        _selectedDay = idx;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _mapList(dynamic raw) {
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw.map<Map<String, dynamic>>((e) {
      if (e is Map<String, dynamic>) return e;
      if (e is Map) return e.map((k, v) => MapEntry(k.toString(), v));
      return <String, dynamic>{};
    }).toList();
  }

  String _ayBasligi() {
    final now = DateTime.now();
    final target = DateTime(now.year, now.month + _ayOfset, 1);
    const aylar = <String>[
      'Ocak', 'Subat', 'Mart', 'Nisan', 'Mayis', 'Haziran',
      'Temmuz', 'Agustos', 'Eylul', 'Ekim', 'Kasim', 'Aralik',
    ];
    return '${aylar[target.month - 1]} ${target.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Tekrar Dene')),
            ],
          ),
        ),
      );
    }

    final d = _data ?? const <String, dynamic>{};
    final ozet = (d['ozet'] as Map?) ?? const {};
    final finans = (d['finans_ozet'] as Map?) ?? const {};
    final konum = (d['konum'] as Map?) ?? const {};
    final takvim = _mapList(d['iklim_takvim']);
    final suruler = _mapList(d['suruler']);
    final uretimler = _mapList(d['son_uretimler'] ?? d['uretimler']);
    final rezervasyonlar = _mapList(d['rezervasyonlar']);
    final danismanAll = _mapList(d['danisman_onerileri'] ?? d['danisman']);

    final activeDay = (takvim.isNotEmpty && _selectedDay >= 0 && _selectedDay < takvim.length)
        ? takvim[_selectedDay]
        : (d['iklim'] as Map<String, dynamic>? ?? const <String, dynamic>{});

    final danisman = danismanAll.where((item) {
      final tur = (item['kategori'] ?? item['tur'] ?? '').toString().toLowerCase();
      if (_danismanFiltre == 'yem') return tur.contains('yem') || tur.contains('stok');
      if (_danismanFiltre == 'asi') return tur.contains('asi') || tur.contains('saglik');
      return true;
    }).toList();

    final konumAdi = (konum['ad'] ?? d['konum_adi'] ?? 'Bogazkale / Corum').toString();
    final duyuru = (d['duyuru'] ?? 'Kaz Ciftligi Takip Sistemine hos geldiniz!').toString();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBAE6FD)),
            ),
            child: Text(
              'Duyuru: $duyuru',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0C4A6E)),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Ciftlik Dashboard & Iklim Takvimi',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text('Konum: $konumAdi', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ActionChipBtn(label: 'Ajanda Planla', color: const Color(0xFF1F2937), onTap: () => widget.onNavigateTab?.call(2)),
                _ActionChipBtn(label: 'Konumu Duzenle', color: const Color(0xFFDC2626), onTap: _load),
                _ActionChipBtn(label: 'Hava Verisini Guncelle', color: const Color(0xFF2563EB), onTap: _load),
                _ActionChipBtn(label: '+ Suru Ekle', color: const Color(0xFF15803D), onTap: () => widget.onNavigateTab?.call(1, ciftlikModul: 'suru')),
                _ActionChipBtn(label: '+ Gunluk Veri', color: const Color(0xFFD97706), onTap: () => widget.onNavigateTab?.call(1, ciftlikModul: 'suru')),
                _ActionChipBtn(label: 'Hizli Urun', color: const Color(0xFF0F766E), onTap: () => widget.onNavigateTab?.call(3)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _IklimHeroCard(day: activeDay, konumAdi: konumAdi),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.75,
            children: [
              _KpiTile(label: 'Mevcut Kaz', value: '${ozet['mevcut_kaz'] ?? 310}', color: const Color(0xFF15803D)),
              _KpiTile(label: 'Toplam Yumurta', value: '${ozet['toplam_yumurta'] ?? 0}', color: const Color(0xFFD97706)),
              _KpiTile(label: 'Toplam Yem', value: '${ozet['toplam_yem_kg'] ?? 50.0} kg', color: const Color(0xFF0284C7)),
              _KpiTile(label: 'Toplam Fire', value: '${ozet['toplam_fire'] ?? 40}', color: const Color(0xFFDC2626)),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_ayBasligi()} - Iklim, Gunduz & Gece Uzunlugu Takvimi',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Takvim Gorunumu'),
                        selected: _takvimModu == 'takvim',
                        onSelected: (_) => setState(() => _takvimModu = 'takvim'),
                      ),
                      ChoiceChip(
                        label: const Text('Gunluk Liste Kayitlari'),
                        selected: _takvimModu == 'liste',
                        onSelected: (_) => setState(() => _takvimModu = 'liste'),
                      ),
                      for (final p in const [('hafta', '1 Hafta'), ('ay', '1 Ay'), ('yil', '1 Yil')])
                        ChoiceChip(
                          label: Text(p.$2),
                          selected: _periyot == p.$1,
                          onSelected: (_) {
                            setState(() => _periyot = p.$1);
                            _load();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => setState(() => _ayOfset--),
                        child: const Text('<- Onceki Ay'),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.tonal(
                        onPressed: () {
                          setState(() => _ayOfset = 0);
                          _load();
                        },
                        child: const Text('Bugun'),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () => setState(() => _ayOfset++),
                        child: const Text('Sonraki Ay ->'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (takvim.isEmpty)
                    const Text('Takvim kaydi bulunamadi.')
                  else if (_takvimModu == 'takvim')
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: takvim.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final g = takvim[i];
                          final selected = i == _selectedDay;
                          return InkWell(
                            onTap: () => setState(() => _selectedDay = i),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 104,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: selected ? const Color(0xFFDCFCE7) : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected ? const Color(0xFF15803D) : Colors.grey.shade300,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    (g['tarih'] ?? '').toString(),
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${g['sicaklik_max'] ?? '-'}° / ${g['sicaklik_min'] ?? '-'}°',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Gun: ${g['gunduz_suresi'] ?? '-'}',
                                    style: const TextStyle(fontSize: 10),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'Gece: ${g['gece_suresi'] ?? '-'}',
                                    style: const TextStyle(fontSize: 10),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  else
                    Column(
                      children: takvim.take(10).map((g) {
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${g['tarih'] ?? '-'} • ${g['durum'] ?? 'Acik'}'),
                          subtitle: Text('Gunduz: ${g['gunduz_suresi'] ?? '-'} • Gece: ${g['gece_suresi'] ?? '-'}'),
                          trailing: Text('${g['sicaklik_max'] ?? '-'}°/${g['sicaklik_min'] ?? '-'}°'),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.55,
            children: [
              _SummaryCard(
                accent: const Color(0xFFD97706),
                title: 'On Siparis (Rezerve)',
                value: '${finans['rezerve_adet'] ?? rezervasyonlar.length} Adet',
                sub: 'Kapora: ${finans['kapora_toplam'] ?? 0} TL',
                onTap: () => widget.onNavigateTab?.call(2),
              ),
              _SummaryCard(
                accent: const Color(0xFF15803D),
                title: 'Satis / Fatura Ozeti',
                value: '${finans['fatura_adet'] ?? 0} Fatura',
                sub: 'Kalan: ${finans['kalan_bakiye'] ?? 0} TL',
                onTap: () => widget.onNavigateTab?.call(2),
              ),
              _SummaryCard(
                accent: const Color(0xFF0D9488),
                title: 'CRM / Cari Modulu',
                value: 'CRM & Rezervasyon',
                sub: 'Cari & hareketler',
                onTap: () => widget.onNavigateTab?.call(2),
              ),
              _SummaryCard(
                accent: const Color(0xFF111827),
                title: 'Siparisler Ekrani',
                value: 'Siparisler ->',
                sub: 'Pazaryeri & talep',
                onTap: () => widget.onNavigateTab?.call(3),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _TableSection(
            title: 'On Siparisler / Siparis Rezervasyonlari',
            badgeText: '${rezervasyonlar.length} Rezerve',
            columns: const ['Rez. No', 'Musteri', 'Urun', 'Miktar', 'Tutar', 'Teslim'],
            rows: rezervasyonlar.map((r) => [
              (r['rezervasyon_no'] ?? '-').toString(),
              (r['musteri_adi'] ?? '-').toString(),
              (r['urun_adi'] ?? '-').toString(),
              (r['miktar'] ?? '-').toString(),
              (r['tahmini_tutar'] ?? '-').toString(),
              (r['teslim_tarihi'] ?? '-').toString(),
            ]).toList(),
            emptyText: 'Henuz satisa donusmemis rezervasyon yok.',
          ),
          const SizedBox(height: 12),
          _TableSection(
            title: 'Kaz Suruleriniz',
            badgeText: 'Tumunu Yonet',
            onBadgeTap: () => widget.onNavigateTab?.call(1, ciftlikModul: 'suru'),
            columns: const ['Suru Adi', 'Irk', 'Mevcut', 'Alis Tarihi'],
            rows: suruler.map((s) => [
              (s['suru_adi'] ?? s['ad'] ?? '-').toString(),
              (s['irk'] ?? '-').toString(),
              '${s['mevcut_sayi'] ?? 0}',
              (s['alis_tarihi'] ?? '-').toString(),
            ]).toList(),
            emptyText: 'Kayitli suru bulunamadi.',
          ),
          const SizedBox(height: 12),
          _TableSection(
            title: 'Son 10 Gunluk Uretim Kaydi',
            badgeText: '+ Kayit Gir',
            onBadgeTap: () => widget.onNavigateTab?.call(1, ciftlikModul: 'suru'),
            columns: const ['Tarih', 'Suru', 'Yumurta', 'Yem', 'Fire', 'Notlar'],
            rows: uretimler.take(10).map((u) => [
              (u['tarih'] ?? '-').toString(),
              (u['suru_adi'] ?? '-').toString(),
              '${u['yumurta'] ?? 0}',
              '${u['yem_kg'] ?? 0} kg',
              '${u['fire'] ?? 0}',
              (u['notlar'] ?? '-').toString(),
            ]).toList(),
            emptyText: 'Gunluk uretim kaydi yok.',
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Suru Danismani - Gunluk Rasyon, Yem Stoku & Asi',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Tumu'),
                        selected: _danismanFiltre == 'tumu',
                        onSelected: (_) => setState(() => _danismanFiltre = 'tumu'),
                      ),
                      ChoiceChip(
                        label: const Text('Yem Stoku'),
                        selected: _danismanFiltre == 'yem',
                        onSelected: (_) => setState(() => _danismanFiltre = 'yem'),
                      ),
                      ChoiceChip(
                        label: const Text('Asi Takvimi'),
                        selected: _danismanFiltre == 'asi',
                        onSelected: (_) => setState(() => _danismanFiltre = 'asi'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (danisman.isEmpty)
                    const Text('Bu filtrede oneride bulunulan kayit yok.')
                  else
                    ...danisman.map((item) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: Colors.grey.shade50,
                          child: ListTile(
                            title: Text(
                              (item['baslik'] ?? item['suru_adi'] ?? 'Oneri').toString(),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text((item['detay'] ?? item['aciklama'] ?? '').toString()),
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IklimHeroCard extends StatelessWidget {
  final Map<String, dynamic> day;
  final String konumAdi;

  const _IklimHeroCard({required this.day, required this.konumAdi});

  @override
  Widget build(BuildContext context) {
    final tarih = (day['tarih'] ?? 'BUGUN').toString();
    final maxT = (day['sicaklik_max'] ?? '4.3').toString();
    final minT = (day['sicaklik_min'] ?? '-1.7').toString();
    final durum = (day['durum'] ?? 'Parcali Bulutlu').toString();
    final nem = (day['nem'] ?? '%71').toString();
    final yagis = (day['yagis'] ?? '0.0 mm').toString();
    final ruzgar = (day['ruzgar'] ?? '10 km/s').toString();
    final dogum = (day['gun_dogumu'] ?? '08:03').toString();
    final batim = (day['gun_batimi'] ?? '17:25').toString();
    final gunduz = (day['gunduz_suresi'] ?? '9 sa 22 dk').toString();
    final gece = (day['gece_suresi'] ?? '14 sa 37 dk').toString();
    final notStr = (day['fotoperiyot_notu'] ??
            'Dogal gun isigi 9 sa 22 dk seviyesindedir. Damizlik kazlarda 13-14 sa aydinlatma planlanabilir.')
        .toString();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF14532D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF15803D),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'BUGUN • $tarih',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              Text(konumAdi, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$maxT° / $minT°',
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
          Text(durum, style: const TextStyle(color: Color(0xFFFDE047), fontSize: 13)),
          const SizedBox(height: 8),
          Text('Nem: $nem  •  Yagis: $yagis  •  Ruzgar: $ruzgar', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.3,
            children: [
              _MiniAstroBox(label: 'Gun Dogumu', value: dogum, border: Colors.white24),
              _MiniAstroBox(label: 'Gun Batimi', value: batim, border: Colors.white24),
              _MiniAstroBox(label: 'Gunduz Uzunlugu', value: gunduz, border: const Color(0xFFEAB308)),
              _MiniAstroBox(label: 'Gece Uzunlugu', value: gece, border: const Color(0xFF60A5FA)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: const LinearProgressIndicator(
              value: 0.39,
              minHeight: 8,
              backgroundColor: Color(0xFF1E3A8A),
              color: Color(0xFFF59E0B),
            ),
          ),
          const SizedBox(height: 8),
          Text(notStr, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _MiniAstroBox extends StatelessWidget {
  final String label;
  final String value;
  final Color border;

  const _MiniAstroBox({required this.label, required this.value, required this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _ActionChipBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionChipBtn({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiTile({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final Color accent;
  final String title;
  final String value;
  final String sub;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.accent,
    required this.title,
    required this.value,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: accent, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
          ],
        ),
      ),
    );
  }
}

class _TableSection extends StatelessWidget {
  final String title;
  final String badgeText;
  final VoidCallback? onBadgeTap;
  final List<String> columns;
  final List<List<String>> rows;
  final String emptyText;

  const _TableSection({
    required this.title,
    required this.badgeText,
    this.onBadgeTap,
    required this.columns,
    required this.rows,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
                OutlinedButton(
                  onPressed: onBadgeTap,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(badgeText, style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              Text(emptyText, style: TextStyle(color: Colors.grey.shade600, fontSize: 12))
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowHeight: 36,
                  dataRowMinHeight: 36,
                  dataRowMaxHeight: 44,
                  columns: columns.map((c) => DataColumn(label: Text(c, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))).toList(),
                  rows: rows
                      .map((r) => DataRow(
                            cells: r.map((v) => DataCell(Text(v, style: const TextStyle(fontSize: 12)))).toList(),
                          ))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}