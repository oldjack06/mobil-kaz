import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';
import 'goose_ai_screen.dart';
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
  int _index = 0;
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
      _index = 0;
    });
  }

  void _openAiWithPrompt(String prompt, List<_NavTab> tabs) {
    final aiIdx = tabs.indexWhere((t) => t.label == 'AI Asistan');
    setState(() {
      _pendingAiPrompt = prompt;
      _aiNonce++;
      if (aiIdx >= 0) _index = aiIdx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <_NavTab>[];

    if (_session.ciftlikYetkisi) {
      tabs.add(
        _NavTab(
          'Dashboard',
          Icons.dashboard,
          GooseDashboardScreen(
            session: _session,
            client: widget.client,
            onAskAi: (p) => _openAiWithPrompt(p, tabs),
          ),
        ),
      );
    }

    tabs.add(
      _NavTab(
        'Pazaryeri',
        Icons.storefront,
        GoosePazaryeriScreen(session: _session, client: widget.client),
      ),
    );

    tabs.add(
      _NavTab(
        'Kaynaklar',
        Icons.menu_book,
        GooseKaynaklarScreen(
          session: _session,
          client: widget.client,
          onAskAi: (p) => _openAiWithPrompt(p, tabs),
        ),
      ),
    );

    if (_session.ciftlikYetkisi) {
      tabs.add(
        _NavTab(
          'CRM',
          Icons.people,
          GooseCrmScreen(session: _session, client: widget.client),
        ),
      );
    }

    tabs.add(
      _NavTab(
        'Mesajlar',
        Icons.chat,
        GooseMesajlarScreen(session: _session, client: widget.client),
      ),
    );

    tabs.add(
      _NavTab(
        'AI Asistan',
        Icons.smart_toy,
        GooseAiScreen(
          key: ValueKey('ai_$_aiNonce'),
          session: _session,
          client: widget.client,
          initialPrompt: _pendingAiPrompt,
        ),
      ),
    );

    final safeIdx = _index >= tabs.length ? 0 : _index;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_session.ciftlikAdi}'),
        actions: [
          if (_session.roller.length > 1)
            PopupMenuButton<String>(
              icon: const Icon(Icons.swap_horiz),
              tooltip: 'Rol Değiştir',
              onSelected: _rolSec,
              itemBuilder: (_) => _session.roller
                  .map((r) => PopupMenuItem(value: r, child: Text('Rol: $r${r == _session.aktifRol ? ' ✓' : ''}')))
                  .toList(),
            ),
          if (widget.onLogout != null)
            IconButton(icon: const Icon(Icons.logout), onPressed: widget.onLogout),
        ],
      ),
      body: tabs[safeIdx].page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIdx,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: tabs.map((t) => NavigationDestination(icon: Icon(t.icon), label: t.label)).toList(),
      ),
    );
  }
}

class _NavTab {
  final String label;
  final IconData icon;
  final Widget page;
  const _NavTab(this.label, this.icon, this.page);
}
