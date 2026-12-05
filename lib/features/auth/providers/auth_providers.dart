import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/models/create_admin_request.dart';
import 'package:frontend/features/auth/models/login_request.dart';
import 'package:frontend/features/auth/repositories/auth_repository.dart';
import 'package:frontend/features/auth/services/auth_token_store.dart';

enum AuthStatus { initializing, unauthenticated, authenticated }

class AuthState {
  final AuthStatus status;
  final AuthUser? user;
  final bool isSubmitting;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
  });

  const AuthState.initializing()
    : status = AuthStatus.initializing,
      user = null,
      isSubmitting = false,
      errorMessage = null;

  const AuthState.unauthenticated({this.errorMessage})
    : status = AuthStatus.unauthenticated,
      user = null,
      isSubmitting = false;

  const AuthState.authenticated(AuthUser this.user)
    : status = AuthStatus.authenticated,
      isSubmitting = false,
      errorMessage = null;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isSuperAdmin => user?.isSuperAdmin ?? false;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DemoCredentialsConfig {
  final bool enabled;
  final String email;
  final String password;

  const DemoCredentialsConfig({
    required this.enabled,
    required this.email,
    required this.password,
  });

  factory DemoCredentialsConfig.fromEnv() => const DemoCredentialsConfig(
    enabled: AppConfig.isDemoCredentialsEnabled,
    email: AppConfig.demoAdminEmail,
    password: AppConfig.demoAdminPassword,
  );
}

final demoCredentialsConfigProvider = Provider<DemoCredentialsConfig>(
  (ref) => DemoCredentialsConfig.fromEnv(),
);

final authTokenStoreProvider = Provider<AuthTokenStore>(
  (ref) => createAuthTokenStore(),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    authDio: ref.watch(authRawDioProvider),
  );
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  final AuthTokenStore _tokenStore;

  AuthNotifier(
    this._authRepository,
    this._tokenStore, {
    bool autoRestore = true,
  }) : super(const AuthState.initializing()) {
    if (autoRestore) {
      Future.microtask(restoreSession);
    }
  }

  AuthNotifier.seeded(
    this._authRepository,
    this._tokenStore,
    AuthState initialState,
  ) : super(initialState);

  Future<void> restoreSession() async {
    try {
      final refreshToken = await _tokenStore.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        if (mounted) {
          state = const AuthState.unauthenticated();
        }
        return;
      }

      final tokens = await _authRepository.refresh(refreshToken);
      _tokenStore.setAccessToken(tokens.accessToken);
      await _tokenStore.saveRefreshToken(tokens.refreshToken);

      final user = await _authRepository.getCurrentUser();
      if (mounted) {
        state = AuthState.authenticated(user);
      }
    } catch (_) {
      await _tokenStore.clear();
      if (mounted) {
        state = const AuthState.unauthenticated();
      }
    }
  }

  Future<bool> login(String email, String password) async {
    if (mounted) {
      state = state.copyWith(isSubmitting: true, clearError: true);
    }
    try {
      final tokens = await _authRepository.login(
        LoginRequest(email: email, password: password),
      );
      _tokenStore.setAccessToken(tokens.accessToken);
      await _tokenStore.saveRefreshToken(tokens.refreshToken);

      final user = await _authRepository.getCurrentUser();
      if (mounted) {
        state = AuthState.authenticated(user);
      }
      return true;
    } on ApiException catch (e) {
      await _tokenStore.clear();
      if (mounted) {
        state = AuthState.unauthenticated(errorMessage: e.message);
      }
      return false;
    } catch (_) {
      await _tokenStore.clear();
      if (mounted) {
        state = const AuthState.unauthenticated(
          errorMessage: 'Unable to sign in. Please try again.',
        );
      }
      return false;
    }
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _authRepository.logout(refreshToken);
      }
    } catch (_) {
      // Clear local authentication state even if backend revocation fails.
    } finally {
      await _tokenStore.clear();
      if (mounted) {
        state = const AuthState.unauthenticated();
      }
    }
  }

  Future<void> handleSessionExpired() async {
    await _tokenStore.clear();
    if (mounted) {
      state = const AuthState.unauthenticated(
        errorMessage: 'Your session expired. Please sign in again.',
      );
    }
  }

  void clearError() {
    if (mounted && state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.watch(authRepositoryProvider),
    ref.watch(authTokenStoreProvider),
  );
});

final adminUsersProvider = FutureProvider<List<AuthUser>>((ref) async {
  return ref.watch(authRepositoryProvider).getAdmins();
});

class AdminCreationState {
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;
  final Map<String, String> fieldErrors;

  const AdminCreationState({
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
    this.fieldErrors = const {},
  });
}

class AdminCreationNotifier extends StateNotifier<AdminCreationState> {
  final Ref _ref;

  AdminCreationNotifier(this._ref) : super(const AdminCreationState());

  Future<bool> createAdmin({
    required String email,
    required String password,
  }) async {
    state = const AdminCreationState(isSubmitting: true);
    try {
      final created = await _ref
          .read(authRepositoryProvider)
          .createAdmin(CreateAdminRequest(email: email, password: password));
      _ref.invalidate(adminUsersProvider);
      if (mounted) {
        state = AdminCreationState(
          successMessage: 'Admin account created for ${created.email}.',
        );
      }
      return true;
    } on ApiException catch (e) {
      if (mounted) {
        state = AdminCreationState(
          errorMessage: e.message,
          fieldErrors: e.fieldErrors ?? const {},
        );
      }
      return false;
    } catch (_) {
      if (mounted) {
        state = const AdminCreationState(
          errorMessage: 'Unable to create admin account right now.',
        );
      }
      return false;
    }
  }

  void clearFeedback() {
    if (mounted) {
      state = const AdminCreationState();
    }
  }
}

final adminCreationProvider =
    StateNotifierProvider<AdminCreationNotifier, AdminCreationState>(
      (ref) => AdminCreationNotifier(ref),
    );
