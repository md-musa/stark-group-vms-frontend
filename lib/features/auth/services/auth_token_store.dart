import 'package:frontend/features/auth/services/auth_token_store_stub.dart'
    if (dart.library.js_interop) 'package:frontend/features/auth/services/auth_token_store_web.dart';

abstract class AuthTokenStore {
  String? get accessToken;

  void setAccessToken(String? token);

  Future<void> saveRefreshToken(String? token);

  Future<String?> readRefreshToken();

  Future<void> clear();
}

AuthTokenStore createAuthTokenStore() => createPlatformAuthTokenStore();
