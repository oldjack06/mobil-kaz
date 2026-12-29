import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'https://kaz.zeonyazilim.com/api';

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
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['token'] != null) {
      await _tokenKaydet(data['token'].toString());
    }
    return data;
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
    required int dolulukOrani,
    required int doluYumurta,
    required int bosYumurta,
    required int oluEmbriyo,
    required String notlar,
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
        'tarih': tarih,
        'doluluk_orani': dolulukOrani,
        'dolu_yumurta': doluYumurta,
        'bos_yumurta': bosYumurta,
        'olu_embriyo': oluEmbriyo,
        'notlar': notlar,
      }),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cikimKaydet({
    required int yuklemeId,
    required bool aktarim,
    required int cikimMakineId,
    required String aktarimTarihi,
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
        'cikim_makinesi_aktarim': aktarim ? 1 : 0,
        'cikim_makine_id': cikimMakineId,
        'cikim_aktarim_tarihi': aktarimTarihi,
        'cikim_baslangic_tarihi': baslangicTarihi,
        'sicaklik': sicaklik,
        'nem': nem,
        'zayif_civciv_sayisi': zayif,
        'deforme_civciv_sayisi': deforme,
        'olu_cikim_sayisi': oluCikim,
        'cikmayan_yumurta_sayisi': cikmayan,
        'durum': durum,
      }),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cevirmeLogKaydet(Map<String, dynamic> payload) async {
    final token = await _tokenAl();
    final res = await http.post(
      Uri.parse('$baseUrl/cevirme_log_kaydet.php'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
