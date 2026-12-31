import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class GooseSession {
  final String baseUrl;
  final String token;
  final int ciftlikId;
  final String ciftlikAdi;
  final String yetkiliAdi;
  final String sehir;
  final String aktifRol;
  final List<String> roller;
  final bool ciftlikYetkisi;
  final bool isAdmin;
  final bool konumHazir;
  final int okunmamisMesaj;
  final int bekleyenSiparis;

  const GooseSession({
    required this.baseUrl,
    required this.token,
    required this.ciftlikId,
    required this.ciftlikAdi,
    required this.yetkiliAdi,
    required this.sehir,
    required this.aktifRol,
    required this.roller,
    required this.ciftlikYetkisi,
    required this.isAdmin,
    required this.konumHazir,
    required this.okunmamisMesaj,
    required this.bekleyenSiparis,
  });

  GooseSession copyWith({
    String? aktifRol,
    bool? ciftlikYetkisi,
    int? okunmamisMesaj,
    int? bekleyenSiparis,
  }) {
    return GooseSession(
      baseUrl: baseUrl,
      token: token,
      ciftlikId: ciftlikId,
      ciftlikAdi: ciftlikAdi,
      yetkiliAdi: yetkiliAdi,
      sehir: sehir,
      aktifRol: aktifRol ?? this.aktifRol,
      roller: roller,
      ciftlikYetkisi: ciftlikYetkisi ?? this.ciftlikYetkisi,
      isAdmin: isAdmin,
      konumHazir: konumHazir,
      okunmamisMesaj: okunmamisMesaj ?? this.okunmamisMesaj,
      bekleyenSiparis: bekleyenSiparis ?? this.bekleyenSiparis,
    );
  }
}

class GooseApiClient {
  static const String defaultBaseUrl = 'https://kaz.zeonyazilim.com/api';

  Map<String, String> _headers(String token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    String baseUrl = defaultBaseUrl,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login.php'),
      headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'cihaz_adi': 'Goose Flutter Mobil',
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Giriş başarısız (${res.statusCode})');
    }
    return (body['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Map<String, dynamic>> register({
    required String ciftlikAdi,
    required String yetkiliAdi,
    required String email,
    required String password,
    String sehir = '',
    String ilce = '',
    String baseUrl = defaultBaseUrl,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/register.php'),
      headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({
        'ciftlik_adi': ciftlikAdi,
        'yetkili_adi': yetkiliAdi,
        'email': email,
        'password': password,
        'sehir': sehir,
        'ilce': ilce,
        'cihaz_adi': 'Goose Flutter Mobil',
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Kayıt başarısız (${res.statusCode})');
    }
    return (body['data'] as Map<String, dynamic>? ?? {});
  }

  Future<GooseSession> fetchMe({
    required String token,
    String baseUrl = defaultBaseUrl,
  }) async {
    final res = await http.get(
      Uri.parse('$baseUrl/me.php'),
      headers: _headers(token),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Profil alınamadı');
    }
    final d = body['data'] as Map<String, dynamic>;
    final rawRoles = (d['roller'] as List<dynamic>? ?? ['tedarikci'])
        .map((e) => e.toString())
        .toList();
    return GooseSession(
      baseUrl: baseUrl,
      token: token,
      ciftlikId: (d['ciftlik_id'] as num?)?.toInt() ?? 0,
      ciftlikAdi: (d['ciftlik_adi'] ?? 'Hattuşa Kaz Çiftliği').toString(),
      yetkiliAdi: (d['yetkili_adi'] ?? '').toString(),
      sehir: (d['sehir'] ?? '').toString(),
      aktifRol: (d['aktif_rol'] ?? 'tedarikci').toString(),
      roller: rawRoles,
      ciftlikYetkisi: d['ciftlik_yetkisi'] == true,
      isAdmin: d['is_admin'] == true,
      konumHazir: d['konum_hazir'] == true,
      okunmamisMesaj: (d['okunmamis_mesaj'] as num?)?.toInt() ?? 0,
      bekleyenSiparis: (d['bekleyen_siparis'] as num?)?.toInt() ?? 0,
    );
  }

  Future<String> rolDegistir(GooseSession session, String hedefRol) async {
    final res = await http.post(
      Uri.parse('${session.baseUrl}/rol_degistir.php'),
      headers: _headers(session.token),
      body: jsonEncode({'hedef_rol': hedefRol}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Rol değiştirilemedi');
    }
    return (body['data']?['aktif_rol'] ?? hedefRol).toString();
  }

  Future<Map<String, dynamic>> dashboardGetir(
    GooseSession session, {
    String periyot = 'hafta',
  }) async {
    final uri = Uri.parse('${session.baseUrl}/dashboard.php')
        .replace(queryParameters: {'periyot': periyot});
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Dashboard alınamadı');
    }
    return (body['data'] as Map<String, dynamic>? ?? {});
  }

  Future<List<dynamic>> ciftlikModulGetir(
    GooseSession session,
    String modul,
  ) async {
    final uri = Uri.parse('${session.baseUrl}/ciftlik_modulleri.php')
        .replace(queryParameters: {'modul': modul});
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Modül verisi alınamadı');
    }
    return (body['data']?['kayitlar'] as List<dynamic>? ?? []);
  }

  Future<void> ciftlikModulKaydet(
    GooseSession session,
    Map<String, dynamic> payload,
  ) async {
    final res = await http.post(
      Uri.parse('${session.baseUrl}/ciftlik_modulleri.php'),
      headers: _headers(session.token),
      body: jsonEncode(payload),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Kayıt başarısız');
    }
  }

  Future<Map<String, dynamic>> crmMuhasebeGetir(
    GooseSession session, {
    String bolum = 'cari_liste',
    int cariId = 0,
  }) async {
    final qp = <String, String>{'bolum': bolum};
    if (cariId > 0) qp['cari_id'] = '$cariId';
    final uri = Uri.parse('${session.baseUrl}/crm_muhasebe.php')
        .replace(queryParameters: qp);
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'CRM/Muhasebe alınamadı');
    }
    return (body['data'] as Map<String, dynamic>? ?? {});
  }

  Future<List<dynamic>> kaynaklarGetir(
    GooseSession session, {
    String q = '',
  }) async {
    final uri = Uri.parse('${session.baseUrl}/kaynaklar.php')
        .replace(queryParameters: q.isEmpty ? null : {'q': q});
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Kaynaklar alınamadı');
    }
    return (body['data']?['kaynaklar'] as List<dynamic>? ?? []);
  }

  Future<Map<String, dynamic>> pazaryeriGetir(
    GooseSession session, {
    String q = '',
  }) async {
    final uri = Uri.parse('${session.baseUrl}/pazaryeri.php')
        .replace(queryParameters: q.isEmpty ? null : {'q': q});
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Pazaryeri alınamadı');
    }
    return (body['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Map<String, dynamic>> mesajlarGetir(
    GooseSession session, {
    int aliciId = 0,
  }) async {
    final uri = Uri.parse('${session.baseUrl}/mesajlar.php').replace(
      queryParameters: aliciId > 0 ? {'alici_id': '$aliciId'} : null,
    );
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Mesajlar alınamadı');
    }
    return (body['data'] as Map<String, dynamic>? ?? {});
  }

  Future<void> mesajGonder(
    GooseSession session,
    int aliciId,
    String mesaj,
  ) async {
    final res = await http.post(
      Uri.parse('${session.baseUrl}/mesajlar.php'),
      headers: _headers(session.token),
      body: jsonEncode({'alici_id': aliciId, 'mesaj': mesaj}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Mesaj gönderilemedi');
    }
  }

  Future<List<dynamic>> crmMusterilerGetir(
    GooseSession session, {
    String q = '',
  }) async {
    final uri = Uri.parse('${session.baseUrl}/crm_musteriler.php')
        .replace(queryParameters: q.isEmpty ? null : {'q': q});
    final res = await http.get(uri, headers: _headers(session.token));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'CRM müşterileri alınamadı');
    }
    return (body['data'] as List<dynamic>? ?? []);
  }

  Future<void> crmMusteriEkle(
    GooseSession session,
    Map<String, dynamic> payload,
  ) async {
    final res = await http.post(
      Uri.parse('${session.baseUrl}/crm_musteriler.php'),
      headers: _headers(session.token),
      body: jsonEncode(payload),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Müşteri eklenemedi');
    }
  }

  Future<Map<String, dynamic>> asistanSor(
    GooseSession session,
    String mesaj, {
    bool sesliMod = false,
  }) async {
    final res = await http.post(
      Uri.parse('${session.baseUrl}/asistan.php'),
      headers: _headers(session.token),
      body: jsonEncode({'mesaj': mesaj, 'sesli_mod': sesliMod}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || body['ok'] != true) {
      throw Exception(body['message'] ?? 'Asistan yanıt veremedi');
    }
    return body;
  }
  Future<List<dynamic>> crmBolumGetir(
    GooseSession session,
    String bolum,
  ) async {
    final uri = Uri.parse('${session.baseUrl}/crm_muhasebe.php').replace(
      queryParameters: Map<String, String>{'bolum': bolum},
    );
    final res = await http.get(uri, headers: _headers(session.token));
    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      final msg = decoded is Map ? (decoded['message'] ?? 'CRM bolumu alinamadi.') : 'CRM bolumu alinamadi.';
      throw Exception(msg.toString());
    }
    final data = decoded['data'];
    if (data is Map<String, dynamic> && data['kayitlar'] is List<dynamic>) {
      return data['kayitlar'] as List<dynamic>;
    }
    if (data is List<dynamic>) return data;
    return <dynamic>[];
  }

  Future<Map<String, dynamic>> crmCariDetayGetir(
    GooseSession session,
    int cariId,
  ) async {
    final uri = Uri.parse('${session.baseUrl}/crm_muhasebe.php').replace(
      queryParameters: Map<String, String>{
        'bolum': 'cari_detay',
        'cari_id': cariId.toString(),
      },
    );
    final res = await http.get(uri, headers: _headers(session.token));
    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      final msg = decoded is Map ? (decoded['message'] ?? 'Cari detayi alinamadi.') : 'Cari detayi alinamadi.';
      throw Exception(msg.toString());
    }
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> crmIslemKaydet(
    GooseSession session,
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('${session.baseUrl}/crm_muhasebe.php');
    final res = await http.post(
      uri,
      headers: _headers(session.token),
      body: jsonEncode(payload),
    );
    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 400 || decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      final msg = decoded is Map ? (decoded['message'] ?? 'CRM islemi kaydedilemedi.') : 'CRM islemi kaydedilemedi.';
      throw Exception(msg.toString());
    }
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{'ok': true};
  }
}
