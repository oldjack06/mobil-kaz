import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GooseDashboardScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final void Function(String prompt)? onAskAi;
  final VoidCallback? onOpenCrm;
  final VoidCallback? onOpenPazaryeri;

  const GooseDashboardScreen({
    super.key,
    required this.session,
    required this.client,
    this.onAskAi,
    this.onOpenCrm,
    this.onOpenPazaryeri,
  });

  @override
  State<GooseDashboardScreen> createState() => _GooseDashboardScreenState();
}

class _GooseDashboardScreenState extends State<GooseDashboardScreen> {
  Map<String, dynamic>? _data;
  String _periyot = 'hafta';
  int _selectedDay = 2;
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
      final d = await widget.client.dashboardGetir(widget.session, periyot: _periyot);
      setState(() => _data = d);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hava = (_data?['hava'] as Map<String, dynamic>? ?? {});
    final kpi = (_data?['kpi'] as Map<String, dynamic>? ?? {});
    final finans = (_data?['finans_ozet'] as Map<String, dynamic>? ?? {});
    final takvim = (_data?['iklim_takvim'] as List<dynamic>? ?? []);
    final rez = (_data?['rezervasyonlar'] as List<dynamic>? ?? []);
    final suruler = (_data?['suruler'] as List<dynamic>? ?? []);
    final uretim = (_data?['son_uretim'] as List<dynamic>? ?? []);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(12)),
            child: Text('Duyuru: ${(_data?['duyuru'] ?? 'Kaz Çiftliği Takip Sistemine hoş geldiniz!')}'),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF14532D)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((hava['tarih_etiket'] ?? 'BUGÜN').toString(), style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(
                  '${hava['sicaklik_max'] ?? '-'}°C / ${hava['sicaklik_min'] ?? '-'}°C  •  ${hava['durum'] ?? ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Konum: ${(_data?['konum'] ?? widget.session.sehir)}  •  Nem: %${hava['nem'] ?? '-'}  •  Rüzgar: ${hava['ruzgar_kmh'] ?? '-'} km/s',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(
                  'Gün Doğumu: ${hava['gun_dogumu'] ?? '-'}  |  Batımı: ${hava['gun_batimi'] ?? '-'}  |  Gündüz: ${hava['gunduz_sure'] ?? '-'}',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text((hava['fotoperiyot_notu'] ?? '').toString(), style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.75,
            children: [
              _MetricCard('Mevcut Kaz', '${kpi['mevcut_kaz'] ?? 0}', const Color(0xFF15803D)),
              _MetricCard('Toplam Yumurta', '${kpi['toplam_yumurta'] ?? 0}', const Color(0xFFD97706)),
              _MetricCard('Toplam Yem', '${kpi['toplam_yem_kg'] ?? 0} kg', const Color(0xFF0284C7)),
              _MetricCard('Toplam Fire', '${kpi['toplam_fire'] ?? 0}', const Color(0xFFDC2626)),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('İklim, Gündüz & Gece Takvimi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(label: const Text('1 Hafta'), selected: _periyot == 'hafta', onSelected: (_) { setState(() => _periyot = 'hafta'); _load(); }),
                      ChoiceChip(label: const Text('1 Ay'), selected: _periyot == 'ay', onSelected: (_) { setState(() => _periyot = 'ay'); _load(); }),
                      ChoiceChip(label: const Text('1 Yıl'), selected: _periyot == 'yil', onSelected: (_) { setState(() => _periyot = 'yil'); _load(); }),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 106,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: takvim.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final g = takvim[i] as Map<String, dynamic>;
                        final sel = i == _selectedDay;
                        return InkWell(
                          onTap: () => setState(() => _selectedDay = i),
                          child: Container(
                            width: 96,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: sel ? const Color(0xFFDCFCE7) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: sel ? const Color(0xFF15803D) : Colors.black12, width: sel ? 2 : 1),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('${g['gun'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('${g['max'] ?? '-'}° / ${g['min'] ?? '-'}°', style: const TextStyle(fontSize: 12)),
                                Text('${g['gunduz'] ?? ''}', style: const TextStyle(fontSize: 10, color: Colors.black54)),
                                Text('${g['durum'] ?? ''}', style: const TextStyle(fontSize: 10, color: Color(0xFF15803D))),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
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
              _ActionSummaryCard(
                title: 'Ön Sipariş (Rezerve)',
                value: '${finans['on_siparis_adet'] ?? 0} Adet • ${finans['on_siparis_tutar'] ?? 0} ₺',
                sub: 'Kapora: ${finans['kapora_toplam'] ?? 0} ₺',
                borderColor: Colors.amber,
                onTap: () => widget.onAskAi?.call('Siparişlerimi göster'),
              ),
              _ActionSummaryCard(
                title: 'Satış / Fatura Özeti',
                value: '${finans['fatura_adet'] ?? 0} Fatura • ${finans['fatura_tutar'] ?? 0} ₺',
                sub: 'Kalan: ${finans['kalan_tutar'] ?? 0} ₺',
                borderColor: Colors.green,
                onTap: widget.onOpenCrm,
              ),
              _ActionSummaryCard(
                title: 'CRM / Cari Modülü',
                value: 'CRM & Rezervasyon',
                sub: 'Müşteri kartları',
                borderColor: Colors.blue,
                onTap: widget.onOpenCrm,
              ),
              _ActionSummaryCard(
                title: 'Siparişler Ekranı',
                value: 'Pazaryerine Git →',
                sub: 'İlan & siparişler',
                borderColor: Colors.black87,
                onTap: widget.onOpenPazaryeri,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionTableCard(
            title: 'Ön Siparişler / Rezervasyonlar',
            rows: rez.map((e) {
              final m = e as Map<String, dynamic>;
              return '${m['rez_no'] ?? ''} • ${m['musteri_adi'] ?? ''} • ${m['miktar'] ?? 0} Adet • ${m['tahmini_tutar'] ?? 0} ₺';
            }).toList(),
            emptyText: 'Henüz satışa dönüşmemiş rezervasyon yok.',
          ),
          const SizedBox(height: 10),
          _SectionTableCard(
            title: 'Kaz Sürüleriniz',
            rows: suruler.map((e) {
              final m = e as Map<String, dynamic>;
              return '${m['ad'] ?? ''} (${m['irk'] ?? ''}) • Mevcut: ${m['mevcut_sayi'] ?? 0}';
            }).toList(),
            emptyText: 'Kayıtlı sürü bulunamadı.',
          ),
          const SizedBox(height: 10),
          _SectionTableCard(
            title: 'Son 10 Günlük Üretim Kaydı',
            rows: uretim.map((e) {
              final m = e as Map<String, dynamic>;
              return '${m['tarih'] ?? ''} • ${m['suru_adi'] ?? ''} • Y:${m['yumurta_sayisi'] ?? 0} • Yem:${m['yem_kg'] ?? 0}kg • Fire:${m['fire_sayisi'] ?? 0}';
            }).toList(),
            emptyText: 'Henüz günlük üretim kaydı yok.',
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title, value;
  final Color color;
  const _MetricCard(this.title, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }
}

class _ActionSummaryCard extends StatelessWidget {
  final String title, value, sub;
  final Color borderColor;
  final VoidCallback? onTap;
  const _ActionSummaryCard({required this.title, required this.value, required this.sub, required this.borderColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: borderColor, width: 4)),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3)],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          Text(sub, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      ),
    );
  }
}

class _SectionTableCard extends StatelessWidget {
  final String title, emptyText;
  final List<String> rows;
  const _SectionTableCard({required this.title, required this.rows, required this.emptyText});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const Divider(),
          if (rows.isEmpty)
            Text(emptyText, style: const TextStyle(color: Colors.black54))
          else
            ...rows.map((r) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(r, style: const TextStyle(fontSize: 12)))),
        ]),
      ),
    );
  }
}
