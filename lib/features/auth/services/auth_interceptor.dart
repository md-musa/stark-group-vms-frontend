import 'dart:async';

import 'package:dio/dio.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/features/auth/services/auth_token_store.dart';

typedef RefreshTokensCallback = Future<String?> Function();
typedef SessionExpiredCallback = FutureOr<void> Function();
typedef RetryRequestCallback = Future<Response<dynamic>> Function(
  RequestOptions options,
);

class AuthInterceptor extends Interceptor {
  static const String _retriedKey = '_authRetried';
  static const String _skipAuthKey = 'skipAuth';

  final AuthTokenStore tokenStore;
  final RefreshTokensCallback refreshTokens;
  final RetryRequestCallback retryRequest;
  final SessionExpiredCallback onSessionExpired;

  Future<String?>? _inFlightRefresh;

  AuthInterceptor({
    required this.tokenStore,
    required this.refreshTokens,
    required this.retryRequest,
    required this.onSessionExpired,
  });

  static bool isPublicAuthPath(String path) {
    return path == AppConfig.authLoginEndpoint ||
        path == AppConfig.authRefreshEndpoint ||
        path == AppConfig.authLogoutEndpoint;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final skipAuth = options.extra[_skipAuthKey] == true;
    if (!skipAuth && !isPublicAuthPath(options.path)) {
      final token = tokenStore.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;

    if (statusCode != 401 ||
        isPublicAuthPath(options.path) ||
        options.extra[_skipAuthKey] == true ||
        options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    final newAccessToken = await _singleFlightRefresh();
    if (newAccessToken == null || newAccessToken.isEmpty) {
      handler.next(err);
      return;
    }

    options.headers['Authorization'] = 'Bearer $newAccessToken';
    options.extra[_retriedKey] = true;

    try {
      final retryResponse = await retryRequest(options);
      handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (_) {
      handler.next(err);
    }
  }

  Future<String?> _singleFlightRefresh() {
    _inFlightRefresh ??= _performRefresh().whenComplete(() {
      _inFlightRefresh = null;
    });
    return _inFlightRefresh!;
  }

  Future<String?> _performRefresh() async {
    try {
      final newAccessToken = await refreshTokens();
      if (newAccessToken == null || newAccessToken.isEmpty) {
        await tokenStore.clear();
        await onSessionExpired();
        return null;
      }
      return newAccessToken;
    } catch (_) {
      await tokenStore.clear();
      await onSessionExpired();
      return null;
    }
  }
}
