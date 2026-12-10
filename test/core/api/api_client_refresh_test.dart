import 'dart:convert';
import 'dart:typed_data';

import 'package:clinic_app/core/api/api_client.dart';
import 'package:clinic_app/core/api/api_endpoints.dart';
import 'package:clinic_app/core/error/api_exception.dart';
import 'package:clinic_app/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryTokenStorage extends TokenStorage {
  String? token;
  String? refreshToken;
  String? _userData;
  bool cleared = false;

  _InMemoryTokenStorage({this.token, this.refreshToken});

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> saveRefreshToken(String token) async => refreshToken = token;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveUserData(String userData) async => _userData = userData;

  @override
  Future<String?> getUserData() async => _userData;

  @override
  Future<void> clearAll() async {
    token = null;
    refreshToken = null;
    _userData = null;
    cleared = true;
  }
}

typedef _RequestHandler =
    Future<ResponseBody> Function(RequestOptions options);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final _RequestHandler handler;

  _FakeHttpClientAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  test('refreshes expired token on 401 and retries original request', () async {
    final storage = _InMemoryTokenStorage(
      token: 'expired-token',
      refreshToken: 'valid-refresh-token',
    );
    var refreshCallCount = 0;
    var protectedCallCount = 0;
    var sessionExpiredCalled = false;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/v1'));
    dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
      protectedCallCount++;
      final authHeader = options.headers['Authorization'];
      if (authHeader == 'Bearer new-access-token') {
        return _jsonResponse({'ok': true}, 200);
      }
      return _jsonResponse({'message': 'Token expired'}, 401);
    });

    final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/v1'));
    refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
      refreshCallCount++;
      expect(options.path, ApiEndpoints.refreshToken);
      expect(options.data, {'refreshToken': 'valid-refresh-token'});
      return _jsonResponse({
        'message': 'Token refreshed',
        'token': 'new-access-token',
        'refreshToken': 'new-refresh-token',
        'role': 'DOCTOR',
        'tenantId': 'clinic-1',
      }, 200);
    });

    final client = ApiClient(
      tokenStorage: storage,
      dio: dio,
      refreshDio: refreshDio,
      onSessionExpired: () => sessionExpiredCalled = true,
    );

    final response = await client.get(ApiEndpoints.doctorProfile);

    expect(response.statusCode, 200);
    expect(response.data, {'ok': true});
    expect(refreshCallCount, 1);
    expect(protectedCallCount, 2);
    expect(await storage.getToken(), 'new-access-token');
    expect(await storage.getRefreshToken(), 'new-refresh-token');
    expect(sessionExpiredCalled, isFalse);
  });

  test('coalesces concurrent 401 refreshes into a single refresh request', () async {
    final storage = _InMemoryTokenStorage(
      token: 'expired-token',
      refreshToken: 'valid-refresh-token',
    );
    var refreshCallCount = 0;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/v1'));
    dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
      if (options.headers['Authorization'] == 'Bearer refreshed-token') {
        return _jsonResponse({'path': options.path}, 200);
      }
      return _jsonResponse({'message': 'Unauthorized'}, 401);
    });

    final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/v1'));
    refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
      refreshCallCount++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return _jsonResponse({
        'message': 'Refreshed',
        'token': 'refreshed-token',
        'refreshToken': 'refreshed-refresh-token',
      }, 200);
    });

    final client = ApiClient(
      tokenStorage: storage,
      dio: dio,
      refreshDio: refreshDio,
    );

    final results = await Future.wait([
      client.get(ApiEndpoints.doctorProfile),
      client.get(ApiEndpoints.doctorQueuePatients),
    ]);

    expect(refreshCallCount, 1);
    expect(results[0].statusCode, 200);
    expect(results[1].statusCode, 200);
  });

  test('clears storage and notifies session expiry when refresh fails', () async {
    final storage = _InMemoryTokenStorage(
      token: 'expired-token',
      refreshToken: 'revoked-refresh-token',
    );
    var sessionExpiredCalled = false;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/v1'));
    dio.httpClientAdapter = _FakeHttpClientAdapter(
      (_) async => _jsonResponse({'message': 'Unauthorized'}, 401),
    );

    final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/v1'));
    refreshDio.httpClientAdapter = _FakeHttpClientAdapter(
      (_) async => _jsonResponse({'message': 'Invalid refresh token'}, 401),
    );

    final client = ApiClient(
      tokenStorage: storage,
      dio: dio,
      refreshDio: refreshDio,
      onSessionExpired: () => sessionExpiredCalled = true,
    );

    await expectLater(
      client.get(ApiEndpoints.doctorProfile),
      throwsA(isA<ApiException>()),
    );

    expect(storage.cleared, isTrue);
    expect(await storage.getToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
    expect(sessionExpiredCalled, isTrue);
  });
}
