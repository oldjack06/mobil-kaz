import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'yeni_parti_screen.dart';
import 'fenerleme_cikim_sheets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _api = ApiService();
  bool _yukleniyor = true;
  Map<String, dynamic> _kpi = {};
  List<dynamic> _makineler = [];
  List<dynamic> _bostaMakineler = [];
  String _siradakiPartiNo = '';

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  Future<void> _yukle() async {
    setState(() => _yukleniyor = true);
    try {
      final res = await _api.kuluckaOzetGetir();
      if (!mounted) return;
      if (res['ok'] == true) {
        final data = res['data'] as Map<String, dynamic>;
        setState(() {
          _kpi = (data['kpi'] as Map<String, dynamic>?) ?? {};
          _makineler = (data['makineler'] as List<dynamic>?) ?? [];
          _bostaMakineler = (data['bosta_makineler'] as List<dynamic>?) ?? [];
          _siradakiPartiNo = data['siradaki_parti_no']?.toString() ?? '';
        });
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Widget _kpiKart(String baslik, String deger, String alt, Color renk) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(baslik, style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(deger, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: renk)),
            const SizedBox(height: 4),
            Text(alt, style: const TextStyle(fontSize: 11, color: Colors.black45)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🥚 Kuluçka Operasyon'),
        backgroundColor: const Color(0xFF14532D),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _yukle, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () async {
              await _api.cikisYap();
              if (!mounted) return;
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFEAB308),
        foregroundColor: Colors.black,
        onPressed: () async {
          final yenilendi = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => YeniPartiScreen(varsayilanPartiNo: _siradakiPartiNo)),
          );
          if (yenilendi == true) _yukle();
        },
        icon: const Icon(Icons.add),
        label: const Text('Yeni Parti'),
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _yukle,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.45,
                    children: [
                      _kpiKart('Makinedeki Yumurta', '${_kpi['makinedeki_yumurta'] ?? 0}', '${_kpi['aktif_kulucka'] ?? 0} aktif yükleme', const Color(0xFF0F172A)),
                      _kpiKart('Çıkım Bekleyen', '${_kpi['cikim_bekleyen_7g'] ?? 0}', '7 gün içinde', const Color(0xFFB45309)),
                      _kpiKart('Döllülük Oranı', '%${_kpi['dolluluk_orani'] ?? 0}', 'Fenerleme ortalaması', const Color(0xFF1D4ED8)),
                      _kpiKart('Tahmini Çıkım', '${_kpi['tahmini_cikim'] ?? 0}', 'Projeksiyon', const Color(0xFF15803D)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Aktif Kuluçka Makineleri', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._makineler.map((mk) {
                    final m = mk as Map<String, dynamic>;
                    final aktifler = (m['aktif_yuklemeler'] as List<dynamic>?) ?? [];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(m['makine_adi']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                Chip(
                                  label: Text(aktifler.isNotEmpty ? 'Çalışıyor' : (m['durum']?.toString() ?? 'Boşta')),
                                  backgroundColor: aktifler.isNotEmpty ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                ),
                              ],
                            ),
                            ...aktifler.map((yk) {
                              final y = yk as Map<String, dynamic>;
                              final gun = (y['gun_bilgi'] as Map<String, dynamic>?)?['gun'] ?? 1;
                              final toplam = (y['gun_bilgi'] as Map<String, dynamic>?)?['toplam'] ?? 30;
                              return Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('${y['alt_parti_kodu']} • ${y['irk']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text('${y['yuklenen_yumurta']} yumurta • $gun/$toplam gün'),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        OutlinedButton(
                                          onPressed: () async {
                                            final ok = await showModalBottomSheet<bool>(
                                              context: context,
                                              isScrollControlled: true,
                                              builder: (_) => FenerlemeSheet(yukleme: y),
                                            );
                                            if (ok == true) _yukle();
                                          },
                                          child: const Text('🔦 Fenerleme'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () async {
                                            final ok = await showModalBottomSheet<bool>(
                                              context: context,
                                              isScrollControlled: true,
                                              builder: (_) => CikimSheet(yukleme: y, bostaMakineler: _bostaMakineler),
                                            );
                                            if (ok == true) _yukle();
                                          },
                                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF15803D), foregroundColor: Colors.white),
                                          child: const Text('🐣 Çıkım'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
