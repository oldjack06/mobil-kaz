import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';
import 'goose_ai_screen.dart';
import 'goose_ciftligim_screen.dart';
import 'goose_crm_screen.dart';
import 'goose_dashboard_screen.dart';
import 'goose_kaynaklar_screen.dart';
import 'goose_mesajlar_screen.dart';
import 'goose_pazaryeri_screen.dart';

class GooseShellScreen extends StatefulWidget {
  final GooseSession session;
  final GooseApiClient client;
  final Widget? ciftlikHome;
  final VoidCallback? onLogout;

  const GooseShellScreen({
    super.key,
    required this.session,
    required this.client,
    this.ciftlikHome,
    this.onLogout,
  });

  @override
  State<GooseShellScreen> createState() => _GooseShellScreenState();
}

class _GooseShellScreenState extends State<GooseShellScreen> {
  late GooseSession _session;
  String _activeRoute = 'dashboard';
  String _ciftlikModul = 'suru';
  String _crmBolum = 'cari_liste';
  String? _pendingAiPrompt;
  int _aiNonce = 0;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
  }

  Future<void> _rolSec(String hedefRol) async {
    final yeniRol = await widget.client.rolDegistir(_session, hedefRol);
    final taze = await widget.client.fetchMe(token: _session.token, baseUrl: _session.baseUrl);
    setState(() {
      _session = taze.copyWith(aktifRol: yeniRol);
      _activeRoute = 'dashboard';
    });
  }

  void _openAi(String prompt) {
    setState(() {
      _pendingAiPrompt = prompt;
      _aiNonce++;
      _activeRoute = 'ai';
    });
  }

  Widget _buildBody() {
    switch (_activeRoute) {
      case 'ciftligim':
        return GooseCiftligimScreen(key: ValueKey('cf_$_ciftlikModul'), session: _session, client: widget.client, initialModul: _ciftlikModul);
      case 'crm':
        return GooseCrmScreen(key: ValueKey('crm_$_crmBolum'), session: _session, client: widget.client, initialBolum: _crmBolum);
      case 'pazaryeri':
        return GoosePazaryeriScreen(session: _session, client: widget.client);
      case 'kaynaklar':
        return GooseKaynaklarScreen(session: _session, client: widget.client, onAskAi: _openAi);
      case 'mesajlar':
        return GooseMesajlarScreen(session: _session, client: widget.client);
      case 'ai':
        return GooseAiScreen(key: ValueKey('ai_$_aiNonce'), session: _session, client: widget.client, initialPrompt: _pendingAiPrompt);
      default:
        return GooseDashboardScreen(
          session: _session,
          client: widget.client,
          onAskAi: _openAi,
          onOpenCrm: () => setState(() { _crmBolum = 'cari_liste'; _activeRoute = 'crm'; }),
          onOpenPazaryeri: () => setState(() => _activeRoute = 'pazaryeri'),
        );
    }
  }

  int _bottomIndex() {
    switch (_activeRoute) {
      case 'pazaryeri': return 1;
      case 'kaynaklar': return 2;
      case 'mesajlar': return 3;
      case 'ai': return 4;
      default: return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF14532D),
        foregroundColor: Colors.white,
        title: Text(_session.ciftlikAdi),
        actions: [
          if (_session.roller.length > 1)
            PopupMenuButton<String>(
              icon: const Icon(Icons.swap_horiz),
              onSelected: _rolSec,
              itemBuilder: (_) => _session.roller
                  .map((r) => PopupMenuItem(value: r, child: Text('Rol: $r${r == _session.aktifRol ? ' ✓' : ''}')))
                  .toList(),
            ),
          if (widget.onLogout != null)
            IconButton(icon: const Icon(Icons.logout), onPressed: widget.onLogout),
        ],
      ),
      drawer: Drawer(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF14532D), Color(0xFF0F172A)]),
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(color: Colors.black26),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(_session.ciftlikAdi, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('${_session.yetkiliAdi} • ${_session.aktifRol}', style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
                ]),
              ),
              _navTile(Icons.dashboard, 'Dashboard', 'dashboard'),
              ExpansionTile(
                collapsedIconColor: Colors.white70,
                iconColor: Colors.amberAccent,
                leading: const Icon(Icons.agriculture, color: Colors.white),
                title: const Text('Çiftliğim', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                children: [
                  _subTile('Sürü & Günlük Yem/Takviye', () { setState(() { _ciftlikModul = 'suru'; _activeRoute = 'ciftligim'; }); }),
                  _subTile('Yem & Takviye Stoku', () { setState(() { _ciftlikModul = 'yem_stok'; _activeRoute = 'ciftligim'; }); }),
                  _subTile('Aşı & Sağlık Takibi', () { setState(() { _ciftlikModul = 'asi'; _activeRoute = 'ciftligim'; }); }),
                  _subTile('Kuluçka Takibi', () { setState(() { _ciftlikModul = 'kulucka'; _activeRoute = 'ciftligim'; }); }),
                  _subTile('Rapor Merkezi', () { setState(() { _ciftlikModul = 'rapor'; _activeRoute = 'ciftligim'; }); }),
                ],
              ),
              ExpansionTile(
                collapsedIconColor: Colors.white70,
                iconColor: Colors.amberAccent,
                leading: const Icon(Icons.account_balance_wallet, color: Colors.white),
                title: const Text('CRM & Muhasebe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                children: [
                  _subTile('CRM Müşteri Yönetimi', () { setState(() { _crmBolum = 'cari_liste'; _activeRoute = 'crm'; }); }),
                  _subTile('Fatura & Satış Kayıtları', () { setState(() { _crmBolum = 'faturalar'; _activeRoute = 'crm'; }); }),
                  _subTile('Kasa & Banka Yönetimi', () { setState(() { _crmBolum = 'kasa_banka'; _activeRoute = 'crm'; }); }),
                  _subTile('Çek / Senet & Vadeli Takip', () { setState(() { _crmBolum = 'cek_vadeli'; _activeRoute = 'crm'; }); }),
                ],
              ),
              _navTile(Icons.storefront, 'Kaz Pazaryeri', 'pazaryeri'),
              _navTile(Icons.menu_book, 'Kaynaklar', 'kaynaklar'),
              _navTile(Icons.chat, 'Mesajlar', 'mesajlar'),
              _navTile(Icons.smart_toy, 'AI Asistan', 'ai'),
            ],
          ),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _bottomIndex(),
        onDestinationSelected: (i) {
          const routes = ['dashboard', 'pazaryeri', 'kaynaklar', 'mesajlar', 'ai'];
          setState(() => _activeRoute = routes[i]);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.storefront), label: 'Pazaryeri'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Kaynaklar'),
          NavigationDestination(icon: Icon(Icons.chat), label: 'Mesajlar'),
          NavigationDestination(icon: Icon(Icons.smart_toy), label: 'AI'),
        ],
      ),
    );
  }

  Widget _navTile(IconData icon, String label, String route) {
    final active = _activeRoute == route;
    return ListTile(
      leading: Icon(icon, color: active ? Colors.amberAccent : Colors.white),
      title: Text(label, style: TextStyle(color: active ? Colors.amberAccent : Colors.white, fontWeight: active ? FontWeight.bold : FontWeight.normal)),
      onTap: () { Navigator.pop(context); setState(() => _activeRoute = route); },
    );
  }

  Widget _subTile(String label, VoidCallback onTap) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 54, right: 16),
      title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
      onTap: () { Navigator.pop(context); onTap(); },
    );
  }
}
