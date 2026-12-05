import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/auth/models/auth_tokens_response.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/features/auth/services/auth_interceptor.dart';

Dio createBaseDio() {
  return Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
}

final Provider<Dio> authRawDioProvider = Provider<Dio>(
  (ref) => createBaseDio(),
);

Future<void> _expireAuthSession(Ref ref) async {
  await ref.read(authProvider.notifier).handleSessionExpired();
}

final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final dio = createBaseDio();
  final rawAuthDio = ref.watch(authRawDioProvider);
  final tokenStore = ref.watch(authTokenStoreProvider);

  dio.interceptors.add(
    AuthInterceptor(
      tokenStore: tokenStore,
      retryRequest: (options) => dio.fetch<dynamic>(options),
      refreshTokens: () async {
        final refreshToken = await tokenStore.readRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          return null;
        }
        final response = await rawAuthDio.post<Map<String, dynamic>>(
          AppConfig.authRefreshEndpoint,
          data: {'refreshToken': refreshToken},
        );
        final tokens = AuthTokensResponse.fromJson(response.data!);
        tokenStore.setAccessToken(tokens.accessToken);
        await tokenStore.saveRefreshToken(tokens.refreshToken);
        return tokens.accessToken;
      },
      onSessionExpired: () => _expireAuthSession(ref),
    ),
  );

  return dio;
});

class ApiClient {
  final Dio dio;

  ApiClient(this.dio);

  Future<Response<T>> _execute<T>(
    Future<Response<T>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'An unexpected error occurred: ${e.toString()}',
      );
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _execute(
      () => dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _execute(
      () => dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _execute(
      () => dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _execute(
      () => dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _execute(
      () => dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> postMultipart<T>(
    String path, {
    required FormData data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) {
    final mergedOptions = (options ?? Options()).copyWith(
      contentType: Headers.multipartFormDataContentType,
    );
    return _execute(
      () => dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: mergedOptions,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      ),
    );
  }

  Future<Response<List<int>>> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) {
    final mergedHeaders = <String, dynamic>{
      'Accept': '*/*',
      ...?options?.headers,
    };
    final mergedOptions = (options ?? Options()).copyWith(
      responseType: ResponseType.bytes,
      headers: mergedHeaders,
    );
    return _execute(
      () => dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: mergedOptions,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      ),
    );
  }
}

final Provider<ApiClient> apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  return ApiClient(dio);
});
