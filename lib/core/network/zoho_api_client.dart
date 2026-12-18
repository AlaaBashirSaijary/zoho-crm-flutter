import 'package:dio/dio.dart';

import '../auth/zoho_auth_service.dart';
import '../error/crm_exception.dart';

/// Thin Dio wrapper that signs requests with `Zoho-oauthtoken` and retries
/// once, with a freshly refreshed token, if Zoho answers 401.
class ZohoApiClient {
  ZohoApiClient(this._auth, {Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 30);
  }

  final ZohoAuthService _auth;
  final Dio _dio;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) => _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, Object body) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool retried = false,
  }) async {
    final token = await _auth.getAccessToken(forceRefresh: retried);
    try {
      final res = await _dio.request<dynamic>(
        '${token.apiDomain}/crm/v8/$path',
        queryParameters: query,
        data: body,
        options: Options(
          method: method,
          headers: {'Authorization': 'Zoho-oauthtoken ${token.value}'},
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      if (res.statusCode == 401) {
        if (retried) {
          throw const AuthException('Zoho rejected the access token.');
        }
        return await _send(
          method,
          path,
          query: query,
          body: body,
          retried: true,
        );
      }
      if (res.statusCode == 204 || res.data == null || res.data == '') {
        return const {}; // no content (e.g. empty search result)
      }
      final data = res.data;
      if (res.statusCode! >= 400) {
        final map = data is Map ? data : const {};
        throw CrmException(
          (map['message'] ?? 'Zoho CRM request failed').toString(),
          code: (map['code'] ?? res.statusCode).toString(),
        );
      }
      return Map<String, dynamic>.from(data as Map);
    } on DioException catch (e) {
      throw CrmException('Network error: ${e.message ?? e.type.name}');
    }
  }
}
