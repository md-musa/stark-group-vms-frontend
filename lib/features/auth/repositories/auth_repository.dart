import 'package:dio/dio.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/auth/models/auth_tokens_response.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/models/create_admin_request.dart';
import 'package:frontend/features/auth/models/login_request.dart';

class AuthRepository {
  final ApiClient apiClient;
  final Dio authDio;

  AuthRepository({required this.apiClient, required this.authDio});

  Future<Response<T>> _executeRaw<T>(
    Future<Response<T>> Function() call,
  ) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'An unexpected error occurred: ${e.toString()}',
      );
    }
  }

  Future<AuthTokensResponse> login(LoginRequest request) async {
    final response = await _executeRaw(
      () => authDio.post<Map<String, dynamic>>(
        AppConfig.authLoginEndpoint,
        data: request.toJson(),
      ),
    );
    return AuthTokensResponse.fromJson(response.data!);
  }

  Future<AuthTokensResponse> refresh(String? refreshToken) async {
    final response = await _executeRaw(
      () => authDio.post<Map<String, dynamic>>(
        AppConfig.authRefreshEndpoint,
        data: {'refreshToken': refreshToken},
      ),
    );
    return AuthTokensResponse.fromJson(response.data!);
  }

  Future<void> logout(String? refreshToken) async {
    await _executeRaw(
      () => authDio.post<void>(
        AppConfig.authLogoutEndpoint,
        data: {'refreshToken': refreshToken},
      ),
    );
  }

  Future<AuthUser> getCurrentUser() async {
    final response = await apiClient.get<Map<String, dynamic>>(
      AppConfig.authMeEndpoint,
    );
    return AuthUser.fromJson(response.data!);
  }

  Future<AuthUser> createAdmin(CreateAdminRequest request) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      AppConfig.adminsEndpoint,
      data: request.toJson(),
    );
    return AuthUser.fromJson(response.data!);
  }

  Future<List<AuthUser>> getAdmins() async {
    final response = await apiClient.get<List<dynamic>>(
      AppConfig.adminsEndpoint,
    );
    final rawList = response.data ?? const [];
    return rawList
        .map((item) => AuthUser.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
