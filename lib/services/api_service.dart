import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'goose_api_client.dart';
import 'goose_session_storage.dart';

class ApiUnauthorizedException implements Exception {
  final String message;
  ApiUnauthorizedException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = GooseApiClient.defaultBaseUrl;

  Future<Map<String, dynamic>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final session = await GooseSessionStorage.readSession();
      final token = session.token;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<void> cikisYap() async {
    await GooseSessionStorage.clearToken();
  }

  Future<Map<String, dynamic>> _decodeEnvelope(http.Response res) async {
    Map<String, dynamic> body = <String, dynamic>{};
    if (res.body.trim().isNotEmpty) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    }

    if (res.statusCode == 401) {
      await GooseSessionStorage.clearToken();
      throw ApiUnauthorizedException(
        (body['message'] ?? 'Oturum süresi doldu').toString(),
      );
    }

    final isOk = body['ok'] == true || body['ok'] == 1;
    if (res.statusCode >= 400 || !isOk) {
      throw Exception(
        (body['message'] ?? 'İstek başarısız (${res.statusCode})').toString(),
      );
    }
    return body;
  }

  Future<Map<String, dynamic>> girisYap(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login.php'),
      headers: await _headers(auth: false),
      body: jsonEncode({
        'email': email,
        'password': password,
        'cihaz_adi': 'Goose Flutter Mobil',
      }),
    );
    final body = await _decodeEnvelope(res);
    final data = (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{});
    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      final prev = await GooseSessionStorage.readSession();
      await GooseSessionStorage.saveSession(
        token: token,
        baseUrl: baseUrl,
        email: (data['email'] ?? email).toString(),
        rememberMe: prev.rememberMe,
      );
    }
    return data;
  }

  Future<Map<String, dynamic>> kuluckaOzetGetir() async {
    final res = await http.get(
      Uri.parse('$baseUrl/kulucka_ozet.php'),
      headers: await _headers(),
    );
    final body = await _decodeEnvelope(res);
    return (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{});
  }

  Future<Map<String, dynamic>> partiKaydet(Map<String, dynamic> payload) async {
    final res = await http.post(
      Uri.parse('$baseUrl/parti_kaydet.php'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    final body = await _decodeEnvelope(res);
    return (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{});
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
    final res = await http.post(
      Uri.parse('$baseUrl/fenerleme_kaydet.php'),
      headers: await _headers(),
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
    final body = await _decodeEnvelope(res);
    return (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{});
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
    final res = await http.post(
      Uri.parse('$baseUrl/cikim_kaydet.php'),
      headers: await _headers(),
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
    final body = await _decodeEnvelope(res);
    return (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{});
  }

  Future<Map<String, dynamic>> cevirmeLogKaydet(Map<String, dynamic> payload) async {
    // API tarafındaki dosya adı cevirme_log.php ise bunu kullan
    final res = await http.post(
      Uri.parse('$baseUrl/cevirme_log.php'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    final body = await _decodeEnvelope(res);
    return (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{});
  }
}