import 'package:frontend/features/auth/services/auth_token_store.dart';

class InMemoryAuthTokenStore implements AuthTokenStore {
  String? _accessToken;
  String? _refreshToken;

  @override
  String? get accessToken => _accessToken;

  @override
  void setAccessToken(String? token) {
    _accessToken = token;
  }

  @override
  Future<void> saveRefreshToken(String? token) async {
    _refreshToken = token;
  }

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

AuthTokenStore createPlatformAuthTokenStore() => InMemoryAuthTokenStore();
