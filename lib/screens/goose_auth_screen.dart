import 'package:flutter/material.dart';
import '../services/goose_api_client.dart';
import '../services/goose_session_storage.dart';

class GooseAuthScreen extends StatefulWidget {
  final GooseApiClient client;
  final void Function(GooseSession session) onAuthenticated;

  const GooseAuthScreen({
    super.key,
    required this.client,
    required this.onAuthenticated,
  });

  @override
  State<GooseAuthScreen> createState() => _GooseAuthScreenState();
}

class _GooseAuthScreenState extends State<GooseAuthScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _ciftlikCtrl = TextEditingController();
  final _yetkiliCtrl = TextEditingController();
  final _sehirCtrl = TextEditingController(text: 'Çorum');
  final _ilceCtrl = TextEditingController(text: 'Boğazkale');

  bool _rememberMe = true;
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadSavedEmail();
  }

  Future<void> _loadSavedEmail() async {
    final saved = await GooseSessionStorage.readSession();
    if (!mounted) return;
    setState(() {
      if (saved.email.isNotEmpty) _emailCtrl.text = saved.email;
      _rememberMe = saved.rememberMe;
    });
  }

  Future<void> _submitLogin() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'E-posta ve şifre giriniz.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.client.login(email: email, password: pass);
      final token = (data['token'] ?? '').toString();
      if (token.isEmpty) {
        throw Exception('Sunucudan oturum anahtarı alınamadı.');
      }
      await GooseSessionStorage.saveSession(
        token: token,
        baseUrl: GooseApiClient.defaultBaseUrl,
        email: email,
        rememberMe: _rememberMe,
      );
      final session = await widget.client.fetchMe(token: token);
      if (mounted) widget.onAuthenticated(session);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitRegister() async {
    final ciftlik = _ciftlikCtrl.text.trim();
    final yetkili = _yetkiliCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (ciftlik.isEmpty || yetkili.isEmpty || email.isEmpty || pass.length < 6) {
      setState(() => _error = 'Çiftlik adı, yetkili adı, e-posta ve en az 6 karakter şifre gerekli.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.client.register(
        ciftlikAdi: ciftlik,
        yetkiliAdi: yetkili,
        email: email,
        password: pass,
        sehir: _sehirCtrl.text.trim(),
        ilce: _ilceCtrl.text.trim(),
      );
      final token = (data['token'] ?? '').toString();
      if (token.isEmpty) {
        throw Exception('Kayıt tamamlandı ancak oturum anahtarı dönmedi.');
      }
      await GooseSessionStorage.saveSession(
        token: token,
        baseUrl: GooseApiClient.defaultBaseUrl,
        email: email,
        rememberMe: _rememberMe,
      );
      final session = await widget.client.fetchMe(token: token);
      if (mounted) widget.onAuthenticated(session);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _ciftlikCtrl.dispose();
    _yetkiliCtrl.dispose();
    _sehirCtrl.dispose();
    _ilceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF14532D), Color(0xFF0F172A)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.agriculture, size: 48, color: Color(0xFF14532D)),
                        const SizedBox(height: 8),
                        const Text(
                          'Hattuşa Kaz Çiftliği',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 14),
                        TabBar(
                          controller: _tabs,
                          onTap: (_) => setState(() => _error = null),
                          tabs: const [
                            Tab(text: 'Giriş Yap'),
                            Tab(text: 'Üye Ol'),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_error != null)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(_error!, style: TextStyle(color: Colors.red.shade800, fontSize: 13)),
                          ),
                        AnimatedBuilder(
                          animation: _tabs,
                          builder: (_, __) {
                            final isRegister = _tabs.index == 1;
                            return Column(
                              children: [
                                if (isRegister) ...[
                                  TextField(
                                    controller: _ciftlikCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Çiftlik Adı',
                                      prefixIcon: Icon(Icons.home_work_outlined),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _yetkiliCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Yetkili Adı Soyadı',
                                      prefixIcon: Icon(Icons.person_outline),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _sehirCtrl,
                                          decoration: const InputDecoration(labelText: 'Şehir', border: OutlineInputBorder()),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _ilceCtrl,
                                          decoration: const InputDecoration(labelText: 'İlçe', border: OutlineInputBorder()),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                TextField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'E-posta',
                                    prefixIcon: Icon(Icons.email_outlined),
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _passCtrl,
                                  obscureText: _obscure,
                                  decoration: InputDecoration(
                                    labelText: 'Şifre',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    border: const OutlineInputBorder(),
                                    suffixIcon: IconButton(
                                      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                                      onPressed: () => setState(() => _obscure = !_obscure),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity: ListTileControlAffinity.leading,
                                  value: _rememberMe,
                                  onChanged: (v) => setState(() => _rememberMe = v ?? true),
                                  title: const Text('Beni hatırla (otomatik giriş)'),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF14532D)),
                                    onPressed: _loading ? null : (isRegister ? _submitRegister : _submitLogin),
                                    child: _loading
                                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                        : Text(isRegister ? 'Üye Ol ve Giriş Yap' : 'Giriş Yap'),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
