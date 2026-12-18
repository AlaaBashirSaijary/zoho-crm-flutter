import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the long-lived refresh token. Only the refresh token is stored;
/// access tokens (1 hour) live in memory only.
abstract class TokenStore {
  Future<String?> readRefreshToken();
  Future<void> writeRefreshToken(String token);
  Future<void> clear();
}

/// Keychain (iOS) / EncryptedSharedPreferences-backed Keystore (Android).
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _key = 'zoho_refresh_token';

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _key);
  @override
  Future<void> writeRefreshToken(String token) =>
      _storage.write(key: _key, value: token);
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class InMemoryTokenStore implements TokenStore {
  String? _token;
  @override
  Future<String?> readRefreshToken() async => _token;
  @override
  Future<void> writeRefreshToken(String token) async => _token = token;
  @override
  Future<void> clear() async => _token = null;
}
