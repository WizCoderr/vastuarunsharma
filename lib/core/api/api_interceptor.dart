import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../data/local/storage_service.dart';
import '../auth/session_events.dart';
import '../errors/exceptions.dart';
import 'api_endpoints.dart';

/// Interceptor to inject auth token, refresh on 401, log and handle errors.
class ApiInterceptor extends Interceptor {
  final StorageService storage;
  final Dio dio;
  final Dio _refreshDio;

  Future<bool>? _refreshing;

  static const String _retryExtraKey = 'auth_retry';

  ApiInterceptor(this.storage, this.dio, {Dio? refreshDio})
    : _refreshDio =
          refreshDio ??
          Dio(
            BaseOptions(
              baseUrl: ApiEndpoints.baseUrl,
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
              responseType: ResponseType.json,
            ),
          );

  bool _isRefreshRequest(RequestOptions options) {
    final path = options.path;
    final uriPath = options.uri.path;
    return path.contains(ApiEndpoints.authRefresh) ||
        uriPath.contains(ApiEndpoints.authRefresh);
  }

  bool _alreadyRetried(RequestOptions options) {
    return options.extra[_retryExtraKey] == true;
  }

  Future<bool> _refreshTokens() {
    final existing = _refreshing;
    if (existing != null) return existing;

    final future = _doRefresh();
    _refreshing = future;
    future.whenComplete(() {
      if (identical(_refreshing, future)) {
        _refreshing = null;
      }
    });
    return future;
  }

  Future<bool> _doRefresh() async {
    final refreshToken = storage.getRefreshToken();
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      await storage.clearAuth();
      return false;
    }

    try {
      final response = await _refreshDio.post(
        ApiEndpoints.authRefresh,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode != null &&
          response.statusCode! >= 400) {
        await storage.clearAuth();
        return false;
      }

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        await storage.clearAuth();
        return false;
      }

      if (data['success'] == false) {
        await storage.clearAuth();
        return false;
      }

      final responseData = data['data'] ?? data;
      if (responseData is! Map<String, dynamic>) {
        await storage.clearAuth();
        return false;
      }

      final token = responseData['token'] as String?;
      final newRefresh = responseData['refreshToken'] as String?;
      if (token == null || token.trim().isEmpty) {
        await storage.clearAuth();
        return false;
      }

      await storage.saveToken(token);
      if (newRefresh != null && newRefresh.trim().isNotEmpty) {
        await storage.saveRefreshToken(newRefresh);
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ApiInterceptor: token refresh failed: $e');
      }
      await storage.clearAuth();
      // Server ended the session (e.g. account approved on another phone):
      // tell the app so it returns to the login screen with the reason.
      final body = e is DioException ? e.response?.data : null;
      if (body is Map && SessionEvents.isSessionEndedCode(body['code'])) {
        final message = body['error'];
        SessionEvents.end(
          message is String && message.isNotEmpty
              ? message
              : 'Your session has expired. Please log in again.',
        );
      }
      return false;
    }
  }

  Future<void> _rejectUnauthorized(
    RequestOptions requestOptions,
    RequestInterceptorHandler? requestHandler,
    ResponseInterceptorHandler? responseHandler,
    ErrorInterceptorHandler? errorHandler,
    Response? response,
  ) async {
    final exception = DioException(
      requestOptions: requestOptions,
      error: AuthException('Unauthorized'),
      response: response,
      type: DioExceptionType.badResponse,
    );
    if (responseHandler != null) {
      return responseHandler.reject(exception);
    }
    if (errorHandler != null) {
      return errorHandler.reject(exception);
    }
    if (requestHandler != null) {
      return requestHandler.reject(exception);
    }
  }

  Future<bool> _tryRefreshAndRetry(
    RequestOptions requestOptions,
    ResponseInterceptorHandler? responseHandler,
    ErrorInterceptorHandler? errorHandler,
    Response? originalResponse,
  ) async {
    if (_isRefreshRequest(requestOptions) || _alreadyRetried(requestOptions)) {
      await _rejectUnauthorized(
        requestOptions,
        null,
        responseHandler,
        errorHandler,
        originalResponse,
      );
      return false;
    }

    final refreshed = await _refreshTokens();
    if (!refreshed) {
      await _rejectUnauthorized(
        requestOptions,
        null,
        responseHandler,
        errorHandler,
        originalResponse,
      );
      return false;
    }

    final newToken = storage.getToken();
    if (newToken != null && newToken.isNotEmpty) {
      requestOptions.headers['Authorization'] = 'Bearer $newToken';
    }
    requestOptions.extra[_retryExtraKey] = true;

    try {
      final retryResponse = await dio.fetch(requestOptions);
      if (responseHandler != null) {
        responseHandler.resolve(retryResponse);
      } else if (errorHandler != null) {
        errorHandler.resolve(retryResponse);
      }
      return true;
    } catch (e) {
      final exception = e is DioException
          ? e
          : DioException(requestOptions: requestOptions, error: e);
      if (responseHandler != null) {
        responseHandler.reject(exception);
      } else if (errorHandler != null) {
        errorHandler.reject(exception);
      }
      return false;
    }
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = storage.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (e) {
      if (kDebugMode) debugPrint('ApiInterceptor: failed to read token: $e');
    }

    if (kDebugMode) {
      debugPrint('--> ${options.method} ${options.uri}');
      debugPrint('Headers: ${options.headers}');
      if (options.data != null) debugPrint('Body: ${options.data}');
    }

    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) async {
    if (kDebugMode) {
      debugPrint('<-- ${response.statusCode} ${response.requestOptions.uri}');
      debugPrint('Response: ${response.data}');
    }

    if (response.statusCode == 401) {
      await _tryRefreshAndRetry(
        response.requestOptions,
        handler,
        null,
        response,
      );
      return;
    }

    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final status = err.response?.statusCode;
    if (status == 401) {
      await _tryRefreshAndRetry(
        err.requestOptions,
        null,
        handler,
        err.response,
      );
      return;
    }

    if (status == 429) {
      final data = err.response?.data;
      String message = 'Too many requests. Please wait and try again.';
      if (data is Map) {
        final error = data['error'];
        final bodyMessage = data['message'];
        if (error is String && error.isNotEmpty) {
          message = error;
        } else if (bodyMessage is String && bodyMessage.isNotEmpty) {
          message = bodyMessage;
        }
      }
      final retryAfter = err.response?.headers.value('retry-after');
      if (retryAfter != null && retryAfter.isNotEmpty) {
        message = '$message (Retry after ${retryAfter}s)';
      }
      return handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: ServerException(message, status),
          response: err.response,
          type: err.type,
        ),
      );
    }

    if (err.type == DioExceptionType.connectionError ||
        err.error is SocketException) {
      return handler.reject(
        DioException(
          requestOptions: err.requestOptions,
          error: NetworkException(err.message ?? 'Network error'),
        ),
      );
    }

    // For other HTTP errors, wrap as ServerException with status
    final message = err.response?.data is Map
        ? (err.response?.data['error'] ??
              err.response?.data['message'] ??
              err.message)
        : err.message;
    return handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        error: ServerException(message?.toString() ?? 'Server error', status),
        response: err.response,
      ),
    );
  }
}
