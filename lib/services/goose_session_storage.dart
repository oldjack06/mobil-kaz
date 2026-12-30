import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'goose_api_client.dart';

class GooseSessionStorage {
  static const _storage = FlutterSecureStorage();
  static const _kToken = 'goose_auth_token';
  static const _kBaseUrl = 'goose_api_base_url';
  static const _kEmail = 'goose_saved_email';
  static const _kRemember = 'goose_remember_me';

  static Future<void> saveSession({
    required String token,
    String baseUrl = GooseApiClient.defaultBaseUrl,
    String email = '',
    bool rememberMe = true,
  }) async {
    await _storage.write(key: _kRemember, value: rememberMe ? '1' : '0');
    if (email.isNotEmpty) {
      await _storage.write(key: _kEmail, value: email);
    }
    if (rememberMe) {
      await _storage.write(key: _kToken, value: token);
      await _storage.write(key: _kBaseUrl, value: baseUrl);
    } else {
      await _storage.delete(key: _kToken);
    }
  }

  static Future<({String? token, String baseUrl, String email, bool rememberMe})> readSession() async {
    final token = await _storage.read(key: _kToken);
    final baseUrl = await _storage.read(key: _kBaseUrl) ?? GooseApiClient.defaultBaseUrl;
    final email = await _storage.read(key: _kEmail) ?? '';
    final rem = (await _storage.read(key: _kRemember)) != '0';
    return (token: token, baseUrl: baseUrl, email: email, rememberMe: rem);
  }

  static Future<void> clearToken() async {
    await _storage.delete(key: _kToken);
  }
}
