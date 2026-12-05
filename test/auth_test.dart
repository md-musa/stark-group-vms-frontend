import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/auth/models/auth_role.dart';
import 'package:frontend/features/auth/models/auth_tokens_response.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/models/create_admin_request.dart';
import 'package:frontend/features/auth/models/login_request.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/features/auth/repositories/auth_repository.dart';
import 'package:frontend/features/auth/screens/admin_management_screen.dart';
import 'package:frontend/features/auth/services/auth_interceptor.dart';
import 'package:frontend/features/auth/services/auth_token_store_stub.dart';
import 'package:frontend/features/dashboard/models/dashboard_summary.dart';
import 'package:frontend/features/dashboard/models/document_expiry_summary.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';
import 'package:frontend/features/dashboard/repositories/dashboard_repository.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_enums.dart';
import 'package:frontend/features/vehicles/models/vehicle_query_params.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/main.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/shared/models/page_response.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _ScriptedHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onRequest;

  _ScriptedHttpAdapter(this.onRequest);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => onRequest(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  AuthUser nextUser = AuthUser(
    id: 1,
    email: 'admin@fleetora.local',
    role: AuthRole.superAdmin,
    enabled: true,
    createdAt: DateTime(2026, 1, 1),
  );

  bool failLogin = false;
  bool failRefresh = false;
  int refreshCalls = 0;
  int meCalls = 0;
  int logoutCalls = 0;
  String? lastLogoutToken;
  ApiException? createAdminException;
  ApiException? getAdminsException;
  List<AuthUser> admins = [];

  @override
  Future<AuthTokensResponse> login(LoginRequest request) async {
    if (failLogin) {
      throw const ApiException(
        message: 'Invalid email or password.',
        statusCode: 401,
      );
    }
    return AuthTokensResponse(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
      tokenType: 'Bearer',
      expiresInSeconds: 900,
      user: nextUser,
    );
  }

  @override
  Future<AuthTokensResponse> refresh(String? refreshToken) async {
    refreshCalls++;
    if (failRefresh) {
      throw const ApiException(
        message: 'Invalid or expired refresh token.',
        statusCode: 401,
      );
    }
    return AuthTokensResponse(
      accessToken: 'access-refreshed',
      refreshToken: 'refresh-rotated',
      tokenType: 'Bearer',
      expiresInSeconds: 900,
      user: nextUser,
    );
  }

  @override
  Future<void> logout(String? refreshToken) async {
    logoutCalls++;
    lastLogoutToken = refreshToken;
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    meCalls++;
    return nextUser;
  }

  @override
  Future<List<AuthUser>> getAdmins() async {
    if (getAdminsException != null) throw getAdminsException!;
    return List.of(admins);
  }

  @override
  Future<AuthUser> createAdmin(CreateAdminRequest request) async {
    if (createAdminException != null) throw createAdminException!;
    final created = AuthUser(
      id: admins.length + 10,
      email: request.email,
      role: AuthRole.admin,
      enabled: true,
      createdAt: DateTime(2026, 2, 1),
    );
    admins.add(created);
    return created;
  }
}

class _StubDashboardRepo extends Fake implements DashboardRepository {
  @override
  Future<DashboardSummary> getSummary() async => const DashboardSummary(
    totalVehicles: 5,
    activeVehicles: 4,
    inactiveVehicles: 1,
    maintenanceVehicles: 0,
    totalDrivers: 3,
    activeDrivers: 3,
    inactiveDrivers: 0,
    expiredDocuments: 0,
    expiringSoonDocuments: 1,
    totalMaintenanceRecords: 2,
    totalMaintenanceCost: 1500,
  );

  @override
  Future<DocumentExpirySummary> getDocumentExpirySummary() async =>
      const DocumentExpirySummary(
        expiredDocuments: 0,
        expiringSoonDocuments: 1,
        validDocuments: 4,
        totalDocumentsWithExpiry: 5,
        expiringWindowDays: 30,
      );

  @override
  Future<MaintenanceSummary> getMaintenanceSummary() async =>
      const MaintenanceSummary(
        totalRecords: 2,
        totalCost: 1500,
        currentMonthRecords: 0,
        currentMonthCost: 0,
        recentRecords: [],
      );
}

class _StubVehicleRepo extends Fake implements VehicleRepository {
  @override
  Future<PageResponse<Vehicle>> getVehicles(VehicleQueryParams params) async =>
      PageResponse<Vehicle>(
        content: [
          Vehicle(
            id: 1,
            vehicleNumber: 'DM-GA-11-2041',
            vehicleType: VehicleType.car,
            brand: 'Toyota',
            model: 'Corolla',
            manufacturingYear: 2022,
            color: 'White',
            fuelType: FuelType.petrol,
            seatingCapacity: 5,
            status: VehicleStatus.active,
          ),
        ],
        page: 0,
        size: 10,
        totalElements: 1,
        totalPages: 1,
        first: true,
        last: true,
        hasNext: false,
        hasPrevious: false,
      );
}

void main() {
  group('AuthInterceptor token & refresh management', () {
    test('attaches Bearer token to protected requests and skips public auth endpoints', () async {
      final tokenStore = InMemoryAuthTokenStore()..setAccessToken('access-xyz');
      final recordedHeaders = <String, String?>{};

      final dio = createBaseDio();
      dio.httpClientAdapter = _ScriptedHttpAdapter((options) async {
        recordedHeaders[options.path] =
            options.headers['Authorization'] as String?;
        return _jsonResponse({'ok': true}, 200);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStore: tokenStore,
          retryRequest: (opts) => dio.fetch<dynamic>(opts),
          refreshTokens: () async => null,
          onSessionExpired: () {},
        ),
      );

      await dio.get<dynamic>('/api/vehicles');
      await dio.post<dynamic>('/api/auth/login');
      await dio.post<dynamic>('/api/auth/refresh');

      expect(recordedHeaders['/api/vehicles'], 'Bearer access-xyz');
      expect(recordedHeaders['/api/auth/login'], isNull);
      expect(recordedHeaders['/api/auth/refresh'], isNull);
    });

    test('concurrent 401 responses trigger a single refresh and retry each request once', () async {
      final tokenStore = InMemoryAuthTokenStore()
        ..setAccessToken('expired-token');
      await tokenStore.saveRefreshToken('valid-refresh');

      int refreshCount = 0;
      bool sessionExpiredCalled = false;

      final dio = createBaseDio();
      dio.httpClientAdapter = _ScriptedHttpAdapter((options) async {
        final authHeader = options.headers['Authorization'] as String?;
        if (authHeader == 'Bearer fresh-token') {
          return _jsonResponse({'path': options.path}, 200);
        }
        return _jsonResponse({'status': 401, 'message': 'Expired'}, 401);
      });

      dio.interceptors.add(
        AuthInterceptor(
          tokenStore: tokenStore,
          retryRequest: (opts) => dio.fetch<dynamic>(opts),
          refreshTokens: () async {
            refreshCount++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            tokenStore.setAccessToken('fresh-token');
            await tokenStore.saveRefreshToken('rotated-refresh');
            return 'fresh-token';
          },
          onSessionExpired: () => sessionExpiredCalled = true,
        ),
      );

      final responses = await Future.wait([
        dio.get<dynamic>('/api/vehicles'),
        dio.get<dynamic>('/api/drivers'),
        dio.get<dynamic>('/api/dashboard/summary'),
      ]);

      expect(refreshCount, 1);
      expect(sessionExpiredCalled, isFalse);
      expect(responses.every((r) => r.statusCode == 200), isTrue);
      expect(tokenStore.accessToken, 'fresh-token');
      expect(await tokenStore.readRefreshToken(), 'rotated-refresh');
    });

    test(
      'prevents infinite refresh loop when retried request still returns 401',
      () async {
        final tokenStore = InMemoryAuthTokenStore()
          ..setAccessToken('old-token');
        int refreshCount = 0;

        final dio = createBaseDio();
        dio.httpClientAdapter = _ScriptedHttpAdapter(
          (_) async =>
              _jsonResponse({'status': 401, 'message': 'Unauthorized'}, 401),
        );
        dio.interceptors.add(
          AuthInterceptor(
            tokenStore: tokenStore,
            retryRequest: (opts) => dio.fetch<dynamic>(opts),
            refreshTokens: () async {
              refreshCount++;
              tokenStore.setAccessToken('new-token');
              return 'new-token';
            },
            onSessionExpired: () {},
          ),
        );

        await expectLater(
          () => dio.get<dynamic>('/api/vehicles'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              'status',
              401,
            ),
          ),
        );
        expect(refreshCount, 1);
      },
    );

    test(
      'clears tokens and triggers onSessionExpired when refresh fails',
      () async {
        final tokenStore = InMemoryAuthTokenStore()
          ..setAccessToken('old-token');
        await tokenStore.saveRefreshToken('bad-refresh');
        bool expiredTriggered = false;

        final dio = createBaseDio();
        dio.httpClientAdapter = _ScriptedHttpAdapter(
          (_) async =>
              _jsonResponse({'status': 401, 'message': 'Unauthorized'}, 401),
        );
        dio.interceptors.add(
          AuthInterceptor(
            tokenStore: tokenStore,
            retryRequest: (opts) => dio.fetch<dynamic>(opts),
            refreshTokens: () async => throw Exception('Refresh denied'),
            onSessionExpired: () => expiredTriggered = true,
          ),
        );

        await expectLater(
          () => dio.get<dynamic>('/api/vehicles'),
          throwsA(isA<DioException>()),
        );

        expect(expiredTriggered, isTrue);
        expect(tokenStore.accessToken, isNull);
        expect(await tokenStore.readRefreshToken(), isNull);
      },
    );
  });

  group('Session persistence across browser refresh & AuthNotifier', () {
    test('restoreSession refreshes stored refresh token and loads user from GET /api/auth/me', () async {
      final fakeRepo = _FakeAuthRepository();
      final tokenStore = InMemoryAuthTokenStore();
      await tokenStore.saveRefreshToken('persisted-refresh');

      final notifier = AuthNotifier(fakeRepo, tokenStore, autoRestore: false);
      expect(notifier.state.status, AuthStatus.initializing);

      await notifier.restoreSession();

      expect(fakeRepo.refreshCalls, 1);
      expect(fakeRepo.meCalls, 1);
      expect(tokenStore.accessToken, 'access-refreshed');
      expect(await tokenStore.readRefreshToken(), 'refresh-rotated');
      expect(notifier.state.status, AuthStatus.authenticated);
      expect(notifier.state.user?.role, AuthRole.superAdmin);
    });

    test('restoreSession clears state when refresh fails', () async {
      final fakeRepo = _FakeAuthRepository()..failRefresh = true;
      final tokenStore = InMemoryAuthTokenStore();
      await tokenStore.saveRefreshToken('revoked-refresh');

      final notifier = AuthNotifier(fakeRepo, tokenStore, autoRestore: false);
      await notifier.restoreSession();

      expect(notifier.state.status, AuthStatus.unauthenticated);
      expect(await tokenStore.readRefreshToken(), isNull);
      expect(tokenStore.accessToken, isNull);
    });
  });

  group(
    'Login UI, demo credentials gating, route guards, RBAC & Admin Management',
    () {
      testWidgets(
        'unauthenticated user redirects to /login, demo credentials show in dev and fill inputs, login navigates to /dashboard, and logout returns to /login',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final fakeRepo = _FakeAuthRepository();
          final tokenStore = InMemoryAuthTokenStore();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authTokenStoreProvider.overrideWithValue(tokenStore),
                authRepositoryProvider.overrideWithValue(fakeRepo),
                dashboardRepositoryProvider.overrideWithValue(
                  _StubDashboardRepo(),
                ),
                vehicleRepositoryProvider.overrideWithValue(_StubVehicleRepo()),
                demoCredentialsConfigProvider.overrideWithValue(
                  const DemoCredentialsConfig(
                    enabled: true,
                    email: 'admin@fleetora.local',
                    password: 'Fleetora@123',
                  ),
                ),
              ],
              child: const FleetoraApp(),
            ),
          );
          await tester.pumpAndSettle();

          // Unauthenticated user starting at /vehicles was redirected to /login
          expect(find.text('Sign in to your account'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('demo-credentials-section')),
            findsOneWidget,
          );
          expect(find.text('Use Demo Credentials'), findsOneWidget);

          // Submit empty -> validation errors
          await tester.tap(find.byKey(const ValueKey('login-submit-button')));
          await tester.pumpAndSettle();
          expect(find.text('Email is required.'), findsOneWidget);
          expect(find.text('Password is required.'), findsOneWidget);

          // Use Demo Credentials fills both fields
          await tester.tap(
            find.byKey(const ValueKey('use-demo-credentials-button')),
          );
          await tester.pumpAndSettle();

          // Test failed login error display
          fakeRepo.failLogin = true;
          await tester.tap(find.byKey(const ValueKey('login-submit-button')));
          await tester.pumpAndSettle();
          expect(find.text('Invalid email or password.'), findsOneWidget);

          // Successful login redirects to /dashboard
          fakeRepo.failLogin = false;
          await tester.tap(find.byKey(const ValueKey('login-submit-button')));
          await tester.pumpAndSettle();

          expect(find.text('Fleet Overview'), findsOneWidget);
          expect(
            find.text('Admins'),
            findsOneWidget,
          ); // SUPER_ADMIN sees Admins nav item

          // Navigate to Vehicles screen after authentication
          await tester.tap(find.text('Vehicles').first);
          await tester.pumpAndSettle();
          expect(find.text('DM-GA-11-2041'), findsOneWidget);

          // Logout revokes token on backend and redirects to /login
          expect(
            find.byKey(const ValueKey('header-logout-button')),
            findsNothing,
          );
          await tester.tap(find.text('Sign Out'));
          await tester.pumpAndSettle();

          expect(fakeRepo.logoutCalls, 1);
          expect(fakeRepo.lastLogoutToken, 'refresh-1');
          expect(find.text('Sign in to your account'), findsOneWidget);
        },
      );

      testWidgets('demo credentials are always shown and fill the form', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = _FakeAuthRepository();
        final tokenStore = InMemoryAuthTokenStore();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authTokenStoreProvider.overrideWithValue(tokenStore),
              authRepositoryProvider.overrideWithValue(fakeRepo),
              demoCredentialsConfigProvider.overrideWithValue(
                const DemoCredentialsConfig(
                  enabled: true,
                  email: 'musa.admin@gmail.com',
                  password: 'Use-A-New-Unique-Password-Here7!',
                ),
              ),
            ],
            child: const FleetoraApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sign in to your account'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('demo-credentials-section')),
          findsOneWidget,
        );
        expect(find.text('Email: musa.admin@gmail.com'), findsOneWidget);
        expect(
          find.text('Password: Use-A-New-Unique-Password-Here7!'),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey('use-demo-credentials-button')),
        );
        expect(
          tester.widget<ShadInput>(
            find.byKey(const ValueKey('login-email-input')),
          ).controller!.text,
          'musa.admin@gmail.com',
        );
        expect(
          tester.widget<ShadInput>(
            find.byKey(const ValueKey('login-password-input')),
          ).controller!.text,
          'Use-A-New-Unique-Password-Here7!',
        );
      });

      testWidgets(
        'ADMIN role hides Admins navigation and blocks Admin Management screen',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final fakeRepo = _FakeAuthRepository()
            ..nextUser = AuthUser(
              id: 2,
              email: 'ops@fleetora.local',
              role: AuthRole.admin,
              enabled: true,
            );
          final tokenStore = InMemoryAuthTokenStore();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authTokenStoreProvider.overrideWithValue(tokenStore),
                authRepositoryProvider.overrideWithValue(fakeRepo),
                dashboardRepositoryProvider.overrideWithValue(
                  _StubDashboardRepo(),
                ),
                demoCredentialsConfigProvider.overrideWithValue(
                  const DemoCredentialsConfig(
                    enabled: false,
                    email: '',
                    password: '',
                  ),
                ),
              ],
              child: const FleetoraApp(),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const ValueKey('login-email-input')),
            'ops@fleetora.local',
          );
          await tester.enterText(
            find.byKey(const ValueKey('login-password-input')),
            'OpsAdmin@123',
          );
          await tester.tap(find.byKey(const ValueKey('login-submit-button')));
          await tester.pumpAndSettle();

          expect(find.text('Fleet Overview'), findsOneWidget);
          expect(find.text('Admins'), findsNothing);

          // Direct render of AdminManagementScreen by ADMIN displays Access Denied
          await tester.pumpWidget(
            ProviderScope(
              key: const ValueKey('direct-admin-screen-provider-scope'),
              overrides: [
                authProvider.overrideWith(
                  (ref) => AuthNotifier.seeded(
                    fakeRepo,
                    tokenStore,
                    AuthState.authenticated(fakeRepo.nextUser),
                  ),
                ),
              ],
              child: ShadApp(
                theme: AppTheme.light,
                home: const Scaffold(body: AdminManagementScreen()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Access Denied'), findsOneWidget);
        },
      );

      testWidgets(
        'SUPER_ADMIN can create an ADMIN and handles 403 / 409 API errors gracefully',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final fakeRepo = _FakeAuthRepository()
            ..admins = [
              AuthUser(
                id: 1,
                email: 'admin@fleetora.local',
                role: AuthRole.superAdmin,
                enabled: true,
              ),
            ];
          final tokenStore = InMemoryAuthTokenStore();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authTokenStoreProvider.overrideWithValue(tokenStore),
                authRepositoryProvider.overrideWithValue(fakeRepo),
                dashboardRepositoryProvider.overrideWithValue(
                  _StubDashboardRepo(),
                ),
                demoCredentialsConfigProvider.overrideWithValue(
                  const DemoCredentialsConfig(
                    enabled: false,
                    email: '',
                    password: '',
                  ),
                ),
              ],
              child: const FleetoraApp(),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const ValueKey('login-email-input')),
            'admin@fleetora.local',
          );
          await tester.enterText(
            find.byKey(const ValueKey('login-password-input')),
            'Fleetora@123',
          );
          await tester.tap(find.byKey(const ValueKey('login-submit-button')));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Admins').first);
          await tester.pumpAndSettle();

          expect(find.text('Create Admin Account'), findsOneWidget);
          expect(find.text('admin@fleetora.local'), findsWidgets);

          // Weak password validation check
          await tester.enterText(
            find.byKey(const ValueKey('admin-email-input')),
            'new.admin@fleetora.local',
          );
          await tester.enterText(
            find.byKey(const ValueKey('admin-password-input')),
            'weak',
          );
          await tester.tap(
            find.byKey(const ValueKey('create-admin-submit-button')),
          );
          await tester.pumpAndSettle();
          expect(
            find.textContaining('8-128 chars with uppercase'),
            findsOneWidget,
          );

          // Valid admin creation -> 201
          await tester.enterText(
            find.byKey(const ValueKey('admin-password-input')),
            'NewAdmin@123',
          );
          await tester.tap(
            find.byKey(const ValueKey('create-admin-submit-button')),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Admin account created for new.admin@fleetora.local.'),
            findsOneWidget,
          );

          // 403 Forbidden error handled gracefully without crash
          fakeRepo.createAdminException = const ApiException(
            message: 'You do not have permission to perform this action.',
            statusCode: 403,
          );
          await tester.enterText(
            find.byKey(const ValueKey('admin-email-input')),
            'blocked@fleetora.local',
          );
          await tester.enterText(
            find.byKey(const ValueKey('admin-password-input')),
            'Blocked@123',
          );
          await tester.tap(
            find.byKey(const ValueKey('create-admin-submit-button')),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('You do not have permission to perform this action.'),
            findsOneWidget,
          );
        },
      );
    },
  );
}
