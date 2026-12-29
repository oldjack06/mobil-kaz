import 'package:material_ui/material_ui.dart';
import '../services/goose_api_client.dart';

class GooseMesajlarScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;

  const GooseMesajlarScreen({super.key, required this.session, required this.client});

  @override
  State<GooseMesajlarScreen> createState() => _GooseMesajlarScreenState();
}

class _GooseMesajlarScreenState extends State<GooseMesajlarScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  List<dynamic> _kisiler = [];
  List<dynamic> _sohbet = [];
  int _seciliAlici = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int? aliciId}) async {
    final target = aliciId ?? _seciliAlici;
    setState(() => _loading = true);
    try {
      final data = await widget.client.mesajlarGetir(widget.session, aliciId: target);
      final kisiler = (data['kisiler'] as List<dynamic>? ?? []);
      var sohbet = (data['sohbet'] as List<dynamic>? ?? []);
      var chosen = target;
      if (chosen == 0 && kisiler.isNotEmpty) {
        chosen = (kisiler.first['id'] as num).toInt();
        final data2 = await widget.client.mesajlarGetir(widget.session, aliciId: chosen);
        sohbet = (data2['sohbet'] as List<dynamic>? ?? []);
      }
      setState(() {
        _kisiler = kisiler;
        _seciliAlici = chosen;
        _sohbet = sohbet;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _gonder() async {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty || _seciliAlici <= 0) return;
    _msgCtrl.clear();
    await widget.client.mesajGonder(widget.session, _seciliAlici, txt);
    await _load(aliciId: _seciliAlici);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_loading) const LinearProgressIndicator(),
        SizedBox(
          height: 54,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            itemCount: _kisiler.length,
            itemBuilder: (_, i) {
              final k = _kisiler[i] as Map<String, dynamic>;
              final id = (k['id'] as num).toInt();
              final okunmamis = (k['okunmamis'] as num?)?.toInt() ?? 0;
              final selected = id == _seciliAlici;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: selected,
                  label: Text('${k['ciftlik_adi']}${okunmamis > 0 ? ' ($okunmamis)' : ''}'),
                  onSelected: (_) => _load(aliciId: id),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _sohbet.length,
            itemBuilder: (_, i) {
              final m = _sohbet[i] as Map<String, dynamic>;
              final mine = (m['gonderen_id'] as num?)?.toInt() == widget.session.ciftlikId;
              return Align(
                alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: mine ? const Color(0xFF15803D) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    (m['mesaj'] ?? '').toString(),
                    style: TextStyle(color: mine ? Colors.white : Colors.black87),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: const InputDecoration(hintText: 'Mesaj yazın...', border: OutlineInputBorder(), isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _gonder, child: const Text('Gönder')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
