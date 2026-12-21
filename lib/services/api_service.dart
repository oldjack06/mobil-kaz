import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Kendi sunucu adresinizi yazın (sonunda slash olmasın)
  static const String baseUrl = 'https://siteniz.com/api';

  Future<String?> _tokenAl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<void> _tokenKaydet(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<void> cikisYap() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  Future<Map<String, dynamic>> girisYap(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'cihaz_adi': 'Flutter Android',
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200 && body['ok'] == true) {
      final token = body['data']?['token']?.toString() ?? '';
      if (token.isNotEmpty) {
        await _tokenKaydet(token);
      }
    }
    return body;
  }

  Future<Map<String, dynamic>> kuluckaOzetGetir() async {
    final token = await _tokenAl();
    final res = await http.get(
      Uri.parse('$baseUrl/kulucka_ozet.php'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> partiKaydet(Map<String, dynamic> payload) async {
    final token = await _tokenAl();
    final res = await http.post(
      Uri.parse('$baseUrl/parti_kaydet.php'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fenerlemeKaydet({
    required int yuklemeId,
    required String tarih,
    required int dolsuzSayisi,
    required int oluEmbriyoSayisi,
    String gozlem = '',
  }) async {
    final token = await _tokenAl();
    final res = await http.post(
      Uri.parse('$baseUrl/fenerleme_kaydet.php'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'yukleme_id': yuklemeId,
        'fenerleme_tarihi': tarih,
        'dolsuz_sayisi': dolsuzSayisi,
        'olu_embriyo_sayisi': oluEmbriyoSayisi,
        'fenerleme_gozlem': gozlem,
      }),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cikimKaydet({
    required int yuklemeId,
    required bool  param($m)
  if ($m.Value -eq 'aktarimTarihi' -or $m.Value -like 'cikim_*aktarim*') { $m.Value } else { 'aktarim' }
,
    required int cikimMakineId,
    required String  param($m)
  if ($m.Value -eq 'aktarimTarihi' -or $m.Value -like 'cikim_*aktarim*') { $m.Value } else { 'aktarim' }
,
    required String baslangicTarihi,
    required double sicaklik,
    required int nem,
    required int zayif,
    required int deforme,
    required int oluCikim,
    required int cikmayan,
    required String durum,
  }) async {
    final token = await _tokenAl();
    final res = await http.post(
      Uri.parse('$baseUrl/cikim_kaydet.php'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'yukleme_id': yuklemeId,
        'cikim_makinesi_ param($m)
  if ($m.Value -eq 'aktarimTarihi' -or $m.Value -like 'cikim_*aktarim*') { $m.Value } else { 'aktarim' }
  param($m)
  if ($m.Value -eq 'aktarimTarihi' -or $m.Value -like 'cikim_*aktarim*') { $m.Value } else { 'aktarim' }
 ? 1 : 0,
        'cikim_makine_id': cikimMakineId,
        'cikim_ param($m)
  if ($m.Value -eq 'aktarimTarihi' -or $m.Value -like 'cikim_*aktarim*') { $m.Value } else { 'aktarim' }
  param($m)
  if ($m.Value -eq 'aktarimTarihi' -or $m.Value -like 'cikim_*aktarim*') { $m.Value } else { 'aktarim' }
,
        'cikim_baslangic_tarihi': baslangicTarihi,
        'sicaklik': sicaklik,
        'nem': nem,
        'zayif_civciv_sayisi': zayif,
        'deforme_civciv_sayisi': deforme,
        'olu_cikim_sayisi': oluCikim,
        'cikmayan_sayisi': cikmayan,
        'durum': durum,
      }),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cevirmeLogKaydet({
    required int partiId,
    int? yuklemeId,
    required double sicaklik,
    required int nem,
    required bool cevirmeYapildi,
    required bool sogutmaSulama,
    String notlar = '',
  }) async {
    final token = await _tokenAl();
    final res = await http.post(
      Uri.parse('$baseUrl/cevirme_log.php'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'parti_id': partiId,
        'yukleme_id': yuklemeId ?? 0,
        'asama_turu': 'Makine',
        'sicaklik': sicaklik,
        'nem': nem,
        'cevirme_yapildi': cevirmeYapildi ? 1 : 0,
        'sogutma_sulama': sogutmaSulama ? 1 : 0,
        'notlar': notlar,
      }),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
