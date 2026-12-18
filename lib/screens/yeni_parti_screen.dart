import 'package:flutter/material.dart';
import '../services/api_service.dart';

class YeniPartiScreen extends StatefulWidget {
  final String varsayilanPartiNo;
  const YeniPartiScreen({super.key, required this.varsayilanPartiNo});

  @override
  State<YeniPartiScreen> createState() => _YeniPartiScreenState();
}

class _YeniPartiScreenState extends State<YeniPartiScreen> {
  final _api = ApiService();
  late final TextEditingController _partiNoCtrl;
  final _anacCtrl = TextEditingController(text: 'DAM-001');
  final _irkCtrl = TextEditingController(text: 'Mamut');
  final _adetCtrl = TextEditingController();
  DateTime _topBas = DateTime.now();
  DateTime _topBit = DateTime.now();
  bool _kaydediliyor = false;

  @override
  void initState() {
    super.initState();
    _partiNoCtrl = TextEditingController(text: widget.varsayilanPartiNo);
  }

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _tarihSec(bool baslangic) async {
    final sec = await showDatePicker(
      context: context,
      initialDate: baslangic ? _topBas : _topBit,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (sec == null) return;
    setState(() {
      if (baslangic) {
        _topBas = sec;
        if (_topBit.isBefore(_topBas)) _topBit = _topBas;
      } else {
        _topBit = sec.isBefore(_topBas) ? _topBas : sec;
      }
    });
  }

  Future<void> _kaydet() async {
    final adet = int.tryParse(_adetCtrl.text.trim()) ?? 0;
    if (adet <= 0) return;
    setState(() => _kaydediliyor = true);
    try {
      final res = await _api.partiKaydet({
        'parti_no': _partiNoCtrl.text.trim(),
        'toplama_tarihi': _fmt(_topBas),
        'toplama_bitis_tarihi': _fmt(_topBit),
        'anac_grubu': _anacCtrl.text.trim(),
        'irk': _irkCtrl.text.trim(),
        'toplanan_yumurta': adet,
      });
      if (!mounted) return;
      if (res['ok'] == true) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gunSayisi = (_topBit.difference(_topBas).inDays).abs() + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Yeni Kuluçka Partisi'), backgroundColor: const Color(0xFF15803D), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _partiNoCtrl, decoration: const InputDecoration(labelText: 'Parti Numarası', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => _tarihSec(true), child: Text('Başlangıç: ${_fmt(_topBas)}'))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: () => _tarihSec(false), child: Text('Bitiş: ${_fmt(_topBit)}'))),
            ],
          ),
          const SizedBox(height: 4),
          Text('$gunSayisi günlük toplama aralığı', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 12),
          TextField(controller: _anacCtrl, decoration: const InputDecoration(labelText: 'Anaç Grubu', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _irkCtrl, decoration: const InputDecoration(labelText: 'Kaz Irkı', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _adetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Toplanan Yumurta Adedi', border: OutlineInputBorder())),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _kaydediliyor ? null : _kaydet,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF15803D), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            child: Text(_kaydediliyor ? 'Kaydediliyor...' : 'Partiyi Oluştur'),
          ),
        ],
      ),
    );
  }
}
