import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _api = ApiService();
  bool _yukleniyor = false;
  String? _hata;

  Future<void> _giris() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final res = await _api.girisYap(_emailCtrl.text.trim(), _passCtrl.text);
      if (!mounted) return;
      if (res['ok'] == true) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      } else {
        setState(() => _hata = res['message']?.toString() ?? 'Giriş başarısız.');
      }
    } catch (e) {
      if (mounted) setState(() => _hata = 'Bağlantı hatası: $e');
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('🥚 Hattuşa Kuluçka', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF14532D))),
                  const SizedBox(height: 6),
                  const Text('Çiftlik operasyon hesabınızla giriş yapın', style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'E-posta veya Kullanıcı Adı', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Şifre', border: OutlineInputBorder()),
                  ),
                  if (_hata != null) ...[
                    const SizedBox(height: 12),
                    Text(_hata!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _yukleniyor ? null : _giris,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(_yukleniyor ? 'Giriş yapılıyor...' : 'Giriş Yap'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
