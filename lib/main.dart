import 'package:material_ui/material_ui.dart';
import 'services/goose_api_client.dart';
import 'screens/goose_shell_screen.dart';

void main() {
  runApp(const GooseApp());
}

class GooseApp extends StatelessWidget {
  const GooseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Goose • Kaz Çiftliği & Ticaret',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF15803D)),
        useMaterial3: true,
      ),
      home: const GooseEntryScreen(),
    );
  }
}

class GooseEntryScreen extends StatefulWidget {
  const GooseEntryScreen({super.key});

  @override
  State<GooseEntryScreen> createState() => _GooseEntryScreenState();
}

class _GooseEntryScreenState extends State<GooseEntryScreen> {
  final GooseApiClient _client = GooseApiClient();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  bool _loading = false;
  String? _error;
  GooseSession? _session;

  Future<void> _girisYap() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _client.login(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      final token = (data['token'] ?? '').toString();
      if (token.isEmpty) {
        throw Exception('Sunucudan oturum tokeni dönmedi.');
      }

      final session = await _client.fetchMe(token: token);
      if (!mounted) return;
      setState(() => _session = session);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _cikisYap() {
    setState(() {
      _session = null;
      _passCtrl.clear();
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session != null) {
      return GooseShellScreen(
        session: session,
        client: _client,
        ciftlikHome: null,
        onLogout: _cikisYap,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Goose Giriş')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'kaz.zeonyazilim.com',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'E-posta',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      onSubmitted: (_) => _loading ? null : _girisYap(),
                      decoration: const InputDecoration(
                        labelText: 'Şifre',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _girisYap,
                        child: Text(_loading ? 'Giriş yapılıyor...' : 'Giriş Yap'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}