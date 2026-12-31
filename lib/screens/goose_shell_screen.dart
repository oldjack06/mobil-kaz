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
  static const String appVersion = '1.0.0+1';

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
    if (!mounted) return;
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
        return GooseCiftligimScreen(
          key: ValueKey('cf_$_ciftlikModul'),
          session: _session,
          client: widget.client,
          initialModul: _ciftlikModul,
        );
      case 'crm':
        return GooseCrmScreen(
          key: ValueKey('crm_$_crmBolum'),
          session: _session,
          client: widget.client,
          initialBolum: _crmBolum,
        );
      case 'pazaryeri':
        return GoosePazaryeriScreen(session: _session, client: widget.client);
      case 'kaynaklar':
        return GooseKaynaklarScreen(session: _session, client: widget.client, onAskAi: _openAi);
      case 'mesajlar':
        return GooseMesajlarScreen(session: _session, client: widget.client);
      case 'ai':
        return GooseAiScreen(
          key: ValueKey('ai_$_aiNonce'),
          session: _session,
          client: widget.client,
          initialPrompt: _pendingAiPrompt,
        );
      case 'profil':
        return _ProfilOzetView(session: _session, version: appVersion);
      case 'admin':
        if (!_session.isAdmin) {
          return const Center(child: Text('Bu alana erişim yetkiniz yok (403).'));
        }
        return _AdminOzetView(session: _session);
      default:
        return GooseDashboardScreen(
          session: _session,
          client: widget.client,
          onAskAi: _openAi,
          onOpenCrm: () => setState(() {
            _crmBolum = 'cari_liste';
            _activeRoute = 'crm';
          }),
          onOpenPazaryeri: () => setState(() => _activeRoute = 'pazaryeri'),
        );
    }
  }

  int _bottomIndex() {
    switch (_activeRoute) {
      case 'pazaryeri':
        return 1;
      case 'kaynaklar':
        return 2;
      case 'mesajlar':
        return 3;
      case 'ai':
        return 4;
      default:
        return 0;
    }
  }

  List<NavigationRailDestination> _railDestinations() {
    final items = <NavigationRailDestination>[
      const NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Panel')),
      const NavigationRailDestination(icon: Icon(Icons.agriculture), label: Text('Çiftliğim')),
      const NavigationRailDestination(icon: Icon(Icons.account_balance_wallet), label: Text('CRM')),
      const NavigationRailDestination(icon: Icon(Icons.storefront), label: Text('Pazar')),
      const NavigationRailDestination(icon: Icon(Icons.chat), label: Text('Mesaj')),
      const NavigationRailDestination(icon: Icon(Icons.smart_toy), label: Text('AI')),
      const NavigationRailDestination(icon: Icon(Icons.person), label: Text('Profil')),
    ];
    if (_session.isAdmin) {
      items.add(const NavigationRailDestination(icon: Icon(Icons.admin_panel_settings), label: Text('Admin')));
    }
    return items;
  }

  int _railIndex() {
    switch (_activeRoute) {
      case 'ciftligim':
        return 1;
      case 'crm':
        return 2;
      case 'pazaryeri':
        return 3;
      case 'mesajlar':
        return 4;
      case 'ai':
        return 5;
      case 'profil':
        return 6;
      case 'admin':
        return _session.isAdmin ? 7 : 0;
      default:
        return 0;
    }
  }

  void _onRailSelect(int idx) {
    const routes = ['dashboard', 'ciftligim', 'crm', 'pazaryeri', 'mesajlar', 'ai', 'profil', 'admin'];
    if (idx >= 0 && idx < routes.length) {
      setState(() => _activeRoute = routes[idx]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 600;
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
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF14532D), Color(0xFF0F172A)],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    DrawerHeader(
                      decoration: const BoxDecoration(color: Colors.black26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(_session.ciftlikAdi, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('${_session.yetkiliAdi} • ${_session.aktifRol}', style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
                        ],
                      ),
                    ),
                    _navTile(Icons.dashboard, 'Dashboard', 'dashboard'),
                    ExpansionTile(
                      collapsedIconColor: Colors.white70,
                      iconColor: Colors.amberAccent,
                      leading: const Icon(Icons.agriculture, color: Colors.white),
                      title: const Text('Çiftliğim', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      children: [
                        _subTile('Sürü & Günlük Yem/Takviye', () => setState(() { _ciftlikModul = 'suru'; _activeRoute = 'ciftligim'; })),
                        _subTile('Yem & Takviye Stoku', () => setState(() { _ciftlikModul = 'yem_stok'; _activeRoute = 'ciftligim'; })),
                        _subTile('Aşı & Sağlık Takibi', () => setState(() { _ciftlikModul = 'asi'; _activeRoute = 'ciftligim'; })),
                        _subTile('Kuluçka Takibi', () => setState(() { _ciftlikModul = 'kulucka'; _activeRoute = 'ciftligim'; })),
                        _subTile('Rapor Merkezi', () => setState(() { _ciftlikModul = 'rapor'; _activeRoute = 'ciftligim'; })),
                      ],
                    ),
                    ExpansionTile(
                      collapsedIconColor: Colors.white70,
                      iconColor: Colors.amberAccent,
                      leading: const Icon(Icons.account_balance_wallet, color: Colors.white),
                      title: const Text('CRM & Muhasebe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      children: [
                        _subTile('CRM Müşteri Yönetimi', () => setState(() { _crmBolum = 'cari_liste'; _activeRoute = 'crm'; })),
                        _subTile('Fatura & Satış Kayıtları', () => setState(() { _crmBolum = 'faturalar'; _activeRoute = 'crm'; })),
                        _subTile('Kasa & Banka Yönetimi', () => setState(() { _crmBolum = 'kasa_banka'; _activeRoute = 'crm'; })),
                        _subTile('Çek / Senet & Vadeli Takip', () => setState(() { _crmBolum = 'cek_vadeli'; _activeRoute = 'crm'; })),
                      ],
                    ),
                    _navTile(Icons.storefront, 'Kaz Pazaryeri', 'pazaryeri'),
                    _navTile(Icons.menu_book, 'Kaynaklar', 'kaynaklar'),
                    _navTile(Icons.chat, 'Mesajlar', 'mesajlar'),
                    _navTile(Icons.smart_toy, 'AI Asistan', 'ai'),
                    _navTile(Icons.person, 'Profilim', 'profil'),
                    if (_session.isAdmin) _navTile(Icons.admin_panel_settings, 'Admin Paneli', 'admin'),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Sürüm: $appVersion', style: TextStyle(color: Colors.white54, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _railIndex(),
              onDestinationSelected: _onRailSelect,
              labelType: NavigationRailLabelType.all,
              destinations: _railDestinations(),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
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
      onTap: () {
        Navigator.pop(context);
        setState(() => _activeRoute = route);
      },
    );
  }

  Widget _subTile(String label, VoidCallback onTap) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 54, right: 16),
      title: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}

class _ProfilOzetView extends StatelessWidget {
  final GooseSession session;
  final String version;
  const _ProfilOzetView({required this.session, required this.version});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.agriculture, color: Color(0xFF14532D)),
            title: Text(session.ciftlikAdi, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${session.yetkiliAdi} • ${session.sehir} • Rol: ${session.aktifRol}'),
          ),
        ),
        const SizedBox(height: 8),
        Text('Roller: ${session.roller.join(', ')}'),
        Text('Konum Hazır: ${session.konumHazir ? 'Evet' : 'Hayır'} • Sürüm: $version'),
      ],
    );
  }
}

class _AdminOzetView extends StatelessWidget {
  final GooseSession session;
  const _AdminOzetView({required this.session});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(
          child: ListTile(
            leading: Icon(Icons.admin_panel_settings, color: Color(0xFF0F172A)),
            title: Text('Admin Denetim Özeti', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Üye onayı, çoklu rol, ilan moderasyonu ve şikayetler /api/admin_ozet.php ile bağlanacak.'),
          ),
        ),
      ],
    );
  }
}
```[cite: 28, 34]