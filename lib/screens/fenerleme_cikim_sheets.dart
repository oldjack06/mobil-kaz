import 'package:flutter/material.dart';
import '../services/api_service.dart';

class FenerlemeSheet extends StatefulWidget {
  final Map<String, dynamic> yukleme;
  const FenerlemeSheet({super.key, required this.yukleme});

  @override
  State<FenerlemeSheet> createState() => _FenerlemeSheetState();
}

class _FenerlemeSheetState extends State<FenerlemeSheet> {
  final _api = ApiService();
  late final TextEditingController _dolsuzCtrl;
  late final TextEditingController _oluCtrl;
  bool _kaydediliyor = false;

  int get _yuklenen => int.tryParse(widget.yukleme['yuklenen_yumurta']?.toString() ?? '0') ?? 0;

  @override
  void initState() {
    super.initState();
    _dolsuzCtrl = TextEditingController(text: widget.yukleme['dolsuz_sayisi']?.toString() ?? '0');
    _oluCtrl = TextEditingController(text: widget.yukleme['olu_embriyo_sayisi']?.toString() ?? '0');
  }

  int get _netDollu {
    final d = int.tryParse(_dolsuzCtrl.text.trim()) ?? 0;
    final o = int.tryParse(_oluCtrl.text.trim()) ?? 0;
    return (_yuklenen - (d + o)).clamp(0, _yuklenen);
  }

  Future<void> _kaydet() async {
    setState(() => _kaydediliyor = true);
    try {
      final bosAdet = int.tryParse(_dolsuzCtrl.text.trim()) ?? 0;
      final oluAdet = int.tryParse(_oluCtrl.text.trim()) ?? 0;
      final doluAdet = _netDollu;
      final oran = _yuklenen > 0 ? ((doluAdet * 100) / _yuklenen).round() : 0;
      final res = await _api.fenerlemeKaydet(
        yuklemeId: int.parse(widget.yukleme['id'].toString()),
        tarih: DateTime.now().toIso8601String().substring(0, 10),
        dolulukOrani: oran,
        doluYumurta: doluAdet,
        bosYumurta: bosAdet,
        oluEmbriyo: oluAdet,
        notlar: '',
      );
      if (!mounted) return;
      if (res['ok'] == true) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('🔦 Fenerleme — ${widget.yukleme['alt_parti_kodu']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text('Net Döllü (Otomatik): $_netDollu / $_yuklenen', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
          const SizedBox(height: 10),
          TextField(controller: _dolsuzCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Boş Yumurta', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _oluCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Ölü Embriyo', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: _kaydediliyor ? null : _kaydet,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEAB308), foregroundColor: Colors.black),
            child: Text(_kaydediliyor ? 'Kaydediliyor...' : 'Fenerleme Kaydet'),
          ),
        ],
      ),
    );
  }
}

class CikimSheet extends StatefulWidget {
  final Map<String, dynamic> yukleme;
  final List<dynamic> bostaMakineler;
  const CikimSheet({super.key, required this.yukleme, required this.bostaMakineler});

  @override
  State<CikimSheet> createState() => _CikimSheetState();
}

class _CikimSheetState extends State<CikimSheet> {
  final _api = ApiService();
  int? _seciliMakineId;
  final _oluCtrl = TextEditingController(text: '0');
  final _cikmayanCtrl = TextEditingController(text: '0');
  final _zayifCtrl = TextEditingController(text: '0');
  final _deformeCtrl = TextEditingController(text: '0');
  bool _kaydediliyor = false;

  int get _kalanDollu {
    final raw = widget.yukleme['dollu_sayisi'];
    if (raw != null) return int.tryParse(raw.toString()) ?? 0;
    final y = int.tryParse(widget.yukleme['yuklenen_yumurta']?.toString() ?? '0') ?? 0;
    return y;
  }

  int get _canli {
    final o = int.tryParse(_oluCtrl.text.trim()) ?? 0;
    final c = int.tryParse(_cikmayanCtrl.text.trim()) ?? 0;
    return (_kalanDollu - (o + c)).clamp(0, _kalanDollu);
  }

  int get _saglikli {
    final z = int.tryParse(_zayifCtrl.text.trim()) ?? 0;
    final d = int.tryParse(_deformeCtrl.text.trim()) ?? 0;
    return (_canli - (z + d)).clamp(0, _canli);
  }

  @override
  void initState() {
    super.initState();
    if (widget.bostaMakineler.isNotEmpty) {
      _seciliMakineId = int.tryParse(widget.bostaMakineler.first['id'].toString());
    }
  }

  Future<void> _kaydet() async {
    setState(() => _kaydediliyor = true);
    try {
      final bugun = DateTime.now().toIso8601String().substring(0, 10);
      final res = await _api.cikimKaydet(
        yuklemeId: int.parse(widget.yukleme['id'].toString()),
        aktarim: _seciliMakineId != null,
        cikimMakineId: _seciliMakineId ?? 0,
        aktarimTarihi: bugun,
        baslangicTarihi: bugun,
        sicaklik: 37.2,
        nem: 70,
        zayif: int.tryParse(_zayifCtrl.text.trim()) ?? 0,
        deforme: int.tryParse(_deformeCtrl.text.trim()) ?? 0,
        oluCikim: int.tryParse(_oluCtrl.text.trim()) ?? 0,
        cikmayan: int.tryParse(_cikmayanCtrl.text.trim()) ?? 0,
        durum: 'Çıkımda',
      );
      if (!mounted) return;
      if (res['ok'] == true) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('🐣 Çıkım Yönetimi — ${widget.yukleme['alt_parti_kodu']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Kalan Döllü: $_kalanDollu • Canlı: $_canli • Sağlıklı: $_saglikli', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: _seciliMakineId,
              decoration: const InputDecoration(labelText: 'Boştaki Çıkım Makinesi', border: OutlineInputBorder()),
              items: widget.bostaMakineler.map((m) {
                final mm = m as Map<String, dynamic>;
                return DropdownMenuItem<int>(
                  value: int.tryParse(mm['id'].toString()),
                  child: Text('${mm['makine_adi']} (${mm['makine_tipi']})'),
                );
              }).toList(),
              onChanged: (v) => setState(() => _seciliMakineId = v),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: _oluCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Ölü Çıkım', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _cikmayanCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Çıkmayan', border: OutlineInputBorder()))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(controller: _zayifCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Zayıf', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _deformeCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Deforme', border: OutlineInputBorder()))),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _kaydediliyor ? null : _kaydet,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF15803D), foregroundColor: Colors.white),
              child: Text(_kaydediliyor ? 'Kaydediliyor...' : 'Çıkım Kaydını Güncelle'),
            ),
          ],
        ),
      ),
    );
  }
}
