import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/features/auth/screens/admin_management_screen.dart';
import 'package:frontend/features/auth/screens/login_screen.dart';
import 'package:frontend/features/dashboard/screens/dashboard_screen.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/screens/add_driver_screen.dart';
import 'package:frontend/features/drivers/screens/driver_detail_screen.dart';
import 'package:frontend/features/drivers/screens/drivers_screen.dart';
import 'package:frontend/features/drivers/screens/edit_driver_screen.dart';
import 'package:frontend/features/settings/screens/settings_screen.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/screens/add_vehicle_screen.dart';
import 'package:frontend/features/vehicles/screens/edit_vehicle_screen.dart';
import 'package:frontend/features/vehicles/screens/vehicle_detail_screen.dart';
import 'package:frontend/features/vehicles/screens/vehicles_screen.dart';
import 'package:frontend/shared/widgets/app_shell.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';

class _AuthRouterRefreshListenable extends ChangeNotifier {
  late final ProviderSubscription<AuthState> _subscription;

  _AuthRouterRefreshListenable(Ref ref) {
    _subscription = ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != next.status || prev?.user?.role != next.user?.role) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _AuthRouterRefreshListenable(ref);
  ref.onDispose(refreshListenable.dispose);

  final router = createAppRouter(
    readAuth: () => ref.read(authProvider),
    refreshListenable: refreshListenable,
  );
  ref.onDispose(router.dispose);
  return router;
});

GoRouter createAppRouter({
  String initialLocation = '/vehicles',
  AuthState Function()? readAuth,
  Listenable? refreshListenable,
}) => GoRouter(
  initialLocation: initialLocation,
  refreshListenable: refreshListenable,
  redirect: readAuth == null
      ? null
      : (context, state) {
          final authState = readAuth();
          final matchedLocation = state.matchedLocation;
          final currentUri = state.uri.toString();

          if (authState.status == AuthStatus.initializing) {
            if (matchedLocation == '/session-check') return null;
            final target =
                (matchedLocation == '/login' || matchedLocation == '/')
                ? '/dashboard'
                : currentUri;
            return '/session-check?redirect=${Uri.encodeComponent(target)}';
          }

          if (authState.status == AuthStatus.unauthenticated) {
            if (matchedLocation == '/login') return null;
            return '/login?redirect=${Uri.encodeComponent(currentUri)}';
          }

          if (matchedLocation == '/login') {
            final target = state.uri.queryParameters['redirect'];
            if (target != null &&
                target.startsWith('/') &&
                !target.startsWith('/login') &&
                !target.startsWith('/session-check') &&
                !(target.startsWith('/admins') && !authState.isSuperAdmin)) {
              return target;
            }
            return '/dashboard';
          }

          if (matchedLocation == '/session-check') {
            final target = state.uri.queryParameters['redirect'];
            if (target != null &&
                target.startsWith('/') &&
                !target.startsWith('/login') &&
                !target.startsWith('/session-check')) {
              if (target.startsWith('/admins') && !authState.isSuperAdmin) {
                return '/dashboard';
              }
              return target;
            }
            return '/dashboard';
          }

          if (matchedLocation == '/') {
            return '/dashboard';
          }

          if (matchedLocation.startsWith('/admins') &&
              !authState.isSuperAdmin) {
            return '/dashboard';
          }

          return null;
        },
  routes: [
    GoRoute(
      path: '/session-check',
      name: 'session-check',
      builder: (context, state) =>
          const Scaffold(body: AppLoadingState(message: 'Checking session...')),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) =>
          LoginScreen(redirectTo: state.uri.queryParameters['redirect']),
    ),
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/vehicles',
          name: 'vehicles',
          builder: (context, state) => const VehiclesScreen(),
          routes: [
            GoRoute(
              path: 'new',
              name: 'add-vehicle',
              builder: (context, state) => const AddVehicleScreen(),
            ),
            GoRoute(
              path: ':id',
              name: 'vehicle-detail',
              builder: (context, state) {
                final id = int.tryParse(state.pathParameters['id'] ?? '');
                return VehicleDetailScreen(vehicleId: id);
              },
              routes: [
                GoRoute(
                  path: 'edit',
                  name: 'edit-vehicle',
                  builder: (context, state) {
                    final id = int.tryParse(state.pathParameters['id'] ?? '');
                    final vehicle = state.extra as Vehicle?;
                    return EditVehicleScreen(vehicleId: id, vehicle: vehicle);
                  },
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/drivers',
          name: 'drivers',
          builder: (context, state) => const DriversScreen(),
          routes: [
            GoRoute(
              path: 'new',
              name: 'add-driver',
              builder: (context, state) => const AddDriverScreen(),
            ),
            GoRoute(
              path: ':id',
              name: 'driver-detail',
              builder: (context, state) {
                final id = int.tryParse(state.pathParameters['id'] ?? '');
                return DriverDetailScreen(driverId: id);
              },
              routes: [
                GoRoute(
                  path: 'edit',
                  name: 'edit-driver',
                  builder: (context, state) {
                    final id = int.tryParse(state.pathParameters['id'] ?? '');
                    final driver = state.extra as Driver?;
                    return EditDriverScreen(driverId: id, driver: driver);
                  },
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/admins',
          name: 'admins',
          builder: (context, state) => const AdminManagementScreen(),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
  ],
);
