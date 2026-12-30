import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';
import '../services/goose_session_storage.dart';
import 'goose_auth_screen.dart';
import 'goose_shell_screen.dart';

class GooseAuthGate extends StatefulWidget {
  const GooseAuthGate({super.key});

  @override
  State<GooseAuthGate> createState() => _GooseAuthGateState();
}

class _GooseAuthGateState extends State<GooseAuthGate> {
  final GooseApiClient _client = GooseApiClient();
  GooseSession? _session;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final saved = await GooseSessionStorage.readSession();
      if (saved.token != null && saved.token!.isNotEmpty) {
        final sess = await _client.fetchMe(token: saved.token!, baseUrl: saved.baseUrl);
        if (!mounted) return;
        setState(() {
          _session = sess;
          _checking = false;
        });
        return;
      }
    } catch (_) {
      await GooseSessionStorage.clearToken();
    }
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _logout() async {
    await GooseSessionStorage.clearToken();
    if (mounted) setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_session != null) {
      return GooseShellScreen(
        session: _session!,
        client: _client,
        onLogout: _logout,
      );
    }
    return GooseAuthScreen(
      client: _client,
      onAuthenticated: (sess) => setState(() => _session = sess),
    );
  }
}
