import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../constants/app_constants.dart';
import '../error/api_exception.dart';
import '../storage/token_storage.dart';
import 'api_endpoints.dart';

/// Centralized HTTP client using Dio.
/// Handles authentication headers, automatic token refresh, error mapping, and logging.
class ApiClient {
  late final Dio _dio;
  late final Dio _refreshDio;
  final TokenStorage _tokenStorage;
  final VoidCallback? _onSessionExpired;

  Future<String?>? _refreshTokenFuture;

  ApiClient({
    required TokenStorage tokenStorage,
    Dio? dio,
    Dio? refreshDio,
    VoidCallback? onSessionExpired,
  }) : _tokenStorage = tokenStorage,
       _onSessionExpired = onSessionExpired {
    final baseOptions = BaseOptions(
      baseUrl: _resolveBaseUrl(),
      connectTimeout: const Duration(
        milliseconds: AppConstants.connectionTimeout,
      ),
      receiveTimeout: const Duration(
        milliseconds: AppConstants.receiveTimeout,
      ),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    _dio = dio ?? Dio(baseOptions);
    _refreshDio = refreshDio ?? Dio(baseOptions);

    _dio.interceptors.addAll([_authInterceptor(), _logInterceptor()]);
    if (refreshDio == null) {
      _refreshDio.interceptors.add(_logInterceptor());
    }
  }

  static String _resolveBaseUrl() {
    if (!dotenv.isInitialized) {
      return 'http://localhost:8080/v1';
    }
    return dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080/v1';
  }

  bool _isPublicAuthEndpoint(String path) {
    return path == ApiEndpoints.login || path == ApiEndpoints.refreshToken;
  }

  /// Adds the Bearer token to every protected outgoing request.
  /// Refreshes the access token on 401 responses and retries once.
  InterceptorsWrapper _authInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!_isPublicAuthEndpoint(options.path) &&
            options.extra['skipAuth'] != true) {
          final token = await _tokenStorage.getToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }

        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final requestOptions = error.requestOptions;

          if (_isPublicAuthEndpoint(requestOptions.path) ||
              requestOptions.extra['_retry'] == true) {
            if (requestOptions.path != ApiEndpoints.login) {
              await _clearSession();
            }
            handler.next(error);
            return;
          }

          final refreshedToken = await _refreshAccessToken();
          if (refreshedToken != null && refreshedToken.isNotEmpty) {
            requestOptions.headers['Authorization'] = 'Bearer $refreshedToken';
            requestOptions.extra['_retry'] = true;

            try {
              final retryResponse = await _dio.fetch(requestOptions);
              handler.resolve(retryResponse);
              return;
            } on DioException catch (retryError) {
              handler.next(retryError);
              return;
            }
          }
        }

        handler.next(error);
      },
    );
  }

  Future<String?> _refreshAccessToken() {
    final inFlight = _refreshTokenFuture;
    if (inFlight != null) return inFlight;

    final future = _performTokenRefresh().whenComplete(() {
      _refreshTokenFuture = null;
    });
    _refreshTokenFuture = future;
    return future;
  }

  Future<String?> _performTokenRefresh() async {
    final storedRefreshToken = await _tokenStorage.getRefreshToken();
    if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
      await _clearSession();
      return null;
    }

    try {
      final response = await _refreshDio.post(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': storedRefreshToken},
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        await _clearSession();
        return null;
      }

      final newToken = data['token']?.toString().trim();
      if (newToken == null || newToken.isEmpty) {
        await _clearSession();
        return null;
      }

      await _tokenStorage.saveToken(newToken);
      final newRefreshToken = data['refreshToken']?.toString().trim();
      if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
        await _tokenStorage.saveRefreshToken(newRefreshToken);
      }

      return newToken;
    } catch (_) {
      await _clearSession();
      return null;
    }
  }

  Future<void> _clearSession() async {
    await _tokenStorage.clearAll();
    _onSessionExpired?.call();
  }

  /// Logs request metadata only; patient data must never be written to logs.
  LogInterceptor _logInterceptor() {
    return LogInterceptor(
      requestBody: false,
      responseBody: false,
      error: false,
      requestHeader: false,
      responseHeader: false,
    );
  }

  // ─── HTTP Methods ─────────────────────────────────────────────────

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
