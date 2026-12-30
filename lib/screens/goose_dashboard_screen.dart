import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';

class GooseDashboardScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final void Function(String prompt)? onAskAi;

  const GooseDashboardScreen({
    super.key,
    required this.session,
    required this.client,
    this.onAskAi,
  });

  @override
  State<GooseDashboardScreen> createState() => _GooseDashboardScreenState();
}

class _GooseDashboardScreenState extends State<GooseDashboardScreen> {
  Map<String, dynamic>? _data;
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
      final d = await widget.client.dashboardGetir(widget.session);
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
    final konum = (_data?['konum'] ?? widget.session.sehir).toString();
    final duyuru = (_data?['duyuru'] ?? 'Kaz Çiftliği Takip Sistemine hoş geldiniz!').toString();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Duyuru: $duyuru', style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Çiftlik Dashboard & İklim Takvimi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
          Text('Konum: $konum', style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => widget.onAskAi?.call('Çiftlik özetimi göster'),
                icon: const Icon(Icons.analytics, size: 18),
                label: const Text('Özet Al'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onAskAi?.call('Kuluçka raporu ver'),
                icon: const Icon(Icons.egg_alt, size: 18),
                label: const Text('Kuluçka Raporu'),
              ),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.cloud_sync, size: 18),
                label: const Text('Hava Verisini Güncelle'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF14532D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (hava['tarih_etiket'] ?? 'BUGÜN').toString(),
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  '${hava['sicaklik_max'] ?? '-'}°C / ${hava['sicaklik_min'] ?? '-'}°C  •  ${hava['durum'] ?? ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ort: ${hava['ortalama'] ?? '-'}°C  •  Nem: %${hava['nem'] ?? '-'}  •  Yağış: ${hava['yagis_mm'] ?? '-'} mm  •  Rüzgar: ${hava['ruzgar_kmh'] ?? '-'} km/s',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 10),
                Text(
                  'Gün Doğumu: ${hava['gun_dogumu'] ?? '-'}  |  Gün Batımı: ${hava['gun_batimi'] ?? '-'}  |  Gündüz: ${hava['gunduz_sure'] ?? '-'}',
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  (hava['fotoperiyot_notu'] ?? '').toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.7,
            children: [
              _KpiCard(title: 'Mevcut Kaz', value: '${kpi['mevcut_kaz'] ?? 0}', color: const Color(0xFF15803D)),
              _KpiCard(title: 'Toplam Yumurta', value: '${kpi['toplam_yumurta'] ?? 0}', color: const Color(0xFFD97706)),
              _KpiCard(title: 'Toplam Yem', value: '${kpi['toplam_yem_kg'] ?? 0} kg', color: const Color(0xFF0284C7)),
              _KpiCard(title: 'Toplam Fire', value: '${kpi['toplam_fire'] ?? 0}', color: const Color(0xFFDC2626)),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  const _KpiCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
