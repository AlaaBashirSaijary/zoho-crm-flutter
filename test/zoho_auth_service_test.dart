import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zoho_crm_flutter/core/auth/token_store.dart';
import 'package:zoho_crm_flutter/core/auth/zoho_auth_service.dart';
import 'package:zoho_crm_flutter/core/config/app_config.dart';
import 'package:zoho_crm_flutter/core/config/data_center.dart';
import 'package:zoho_crm_flutter/core/error/crm_exception.dart';

/// Fake HTTP layer: counts token calls and returns canned JSON.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.response);
  Map<String, dynamic> response;
  int calls = 0;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<List<int>>? s,
    Future<void>? c,
  ) async {
    calls++;
    last = o;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _config = AppConfig(
  clientId: 'id',
  clientSecret: 'secret',
  dataCenter: DataCenter.eu,
  forceMock: false,
);

void main() {
  late _FakeAdapter adapter;
  late InMemoryTokenStore store;
  late DateTime now;
  late ZohoAuthService auth;

  setUp(() {
    adapter = _FakeAdapter({
      'access_token': 'A1',
      'expires_in': 3600,
      'api_domain': 'https://www.zohoapis.eu',
    });
    store = InMemoryTokenStore();
    now = DateTime(2026, 1, 1);
    final dio = Dio()..httpClientAdapter = adapter;
    auth = ZohoAuthService(
      config: _config,
      store: store,
      dio: dio,
      clock: () => now,
    );
  });

  test('throws AuthException when there is no refresh token', () {
    expect(auth.getAccessToken(), throwsA(isA<AuthException>()));
  });

  test('concurrent callers share a single refresh request', () async {
    await store.writeRefreshToken('R');
    final tokens = await Future.wait([
      for (var i = 0; i < 5; i++) auth.getAccessToken(),
    ]);
    expect(adapter.calls, 1);
    expect(tokens.map((t) => t.value).toSet(), {'A1'});
    expect(
      adapter.last!.uri.toString(),
      'https://accounts.zoho.eu/oauth/v2/token',
    );
  });

  test('token is cached, then refreshed shortly before expiry', () async {
    await store.writeRefreshToken('R');
    await auth.getAccessToken();
    await auth.getAccessToken();
    expect(adapter.calls, 1);
    now = now.add(const Duration(minutes: 59, seconds: 30));
    await auth.getAccessToken();
    expect(adapter.calls, 2);
  });

  test('error body from Zoho becomes AuthException', () async {
    await store.writeRefreshToken('R');
    adapter.response = {'error': 'invalid_code'};
    expect(auth.getAccessToken(), throwsA(isA<AuthException>()));
  });

  test('grant code exchange stores the refresh token', () async {
    adapter.response = {
      'access_token': 'A',
      'refresh_token': 'RT',
      'expires_in': 3600,
    };
    await auth.exchangeGrantCode(' code ');
    expect(await store.readRefreshToken(), 'RT');
  });
}
