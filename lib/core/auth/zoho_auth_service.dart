import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../error/crm_exception.dart';
import 'token_store.dart';

class AccessToken {
  const AccessToken(this.value, this.apiDomain, this.expiresAt);
  final String value;
  final String apiDomain;
  final DateTime expiresAt;

  /// Treated as expired 60 s early so a request never goes out with a token
  /// that dies in flight.
  bool isValidAt(DateTime now) =>
      now.isBefore(expiresAt.subtract(const Duration(seconds: 60)));
}

/// Handles the OAuth 2.0 token lifecycle against `accounts.zoho.*`.
///
/// Safety properties:
///  * the refresh token is kept in secure storage, never in logs or state;
///  * access tokens are cached in memory and reused until ~1 min before expiry
///    (Zoho limits how many access tokens can be minted per refresh token);
///  * concurrent callers share ONE in-flight refresh (single-flight), so ten
///    parallel requests never trigger ten refreshes.
class ZohoAuthService {
  ZohoAuthService({
    required this.config,
    required this.store,
    Dio? dio,
    DateTime Function()? clock,
  }) : _dio = dio ?? Dio(),
       _now = clock ?? DateTime.now;

  final AppConfig config;
  final TokenStore store;
  final Dio _dio;
  final DateTime Function() _now;

  AccessToken? _cached;
  Future<AccessToken>? _inFlight;

  String get _tokenUrl => '${config.dataCenter.accountsUrl}/oauth/v2/token';

  Future<bool> get isConnected async =>
      (await store.readRefreshToken())?.isNotEmpty ?? false;

  /// Returns a valid access token, refreshing it only when needed.
  Future<AccessToken> getAccessToken({bool forceRefresh = false}) {
    final cached = _cached;
    if (!forceRefresh && cached != null && cached.isValidAt(_now())) {
      return Future.value(cached);
    }
    return _inFlight ??= _refresh().whenComplete(() => _inFlight = null);
  }

  Future<AccessToken> _refresh() async {
    final refreshToken = await store.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const AuthException('Not connected to Zoho CRM.');
    }
    final data = await _post({
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
      'client_id': config.clientId,
      'client_secret': config.clientSecret,
    });
    return _cached = _parseAccess(data);
  }

  /// Self Client flow: exchange the one-time grant code (valid only a few
  /// minutes) for a refresh token and persist it.
  Future<void> exchangeGrantCode(String code) async {
    final data = await _post({
      'grant_type': 'authorization_code',
      'code': code.trim(),
      'client_id': config.clientId,
      'client_secret': config.clientSecret,
    });
    final refresh = data['refresh_token'] as String?;
    if (refresh == null) {
      throw const AuthException(
        'Zoho did not return a refresh token. Generate a new grant code.',
      );
    }
    await store.writeRefreshToken(refresh);
    _cached = _parseAccess(data);
  }

  Future<void> signOut() async {
    _cached = null;
    await store.clear();
  }

  AccessToken _parseAccess(Map<String, dynamic> d) {
    final token = d['access_token'] as String?;
    if (token == null) {
      throw AuthException(
        'Token endpoint error: ${d['error'] ?? 'no access_token'}',
      );
    }
    final seconds = (d['expires_in'] as num?)?.toInt() ?? 3600;
    return AccessToken(
      token,
      (d['api_domain'] as String?) ?? config.dataCenter.defaultApiDomain,
      _now().add(Duration(seconds: seconds)),
    );
  }

  /// Zoho answers token errors with HTTP 200 and `{"error": "..."}`.
  Future<Map<String, dynamic>> _post(Map<String, String> form) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        _tokenUrl,
        data: form,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final body = res.data ?? {};
      if (body['error'] != null) {
        final err = body['error'].toString();
        // invalid_code / invalid_client / invalid_token ... => reconnect.
        throw AuthException('Zoho rejected the credentials ($err).', code: err);
      }
      return body;
    } on DioException catch (e) {
      throw CrmException(
        'Network error while contacting Zoho accounts: '
        '${e.message ?? e.type.name}',
      );
    }
  }
}
