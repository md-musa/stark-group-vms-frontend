import 'package:go_router/go_router.dart';
import 'package:frontend/features/dashboard/screens/dashboard_screen.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/screens/add_driver_screen.dart';
import 'package:frontend/features/drivers/screens/driver_detail_screen.dart';
import 'package:frontend/features/drivers/screens/drivers_screen.dart';
import 'package:frontend/features/drivers/screens/edit_driver_screen.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/screens/add_vehicle_screen.dart';
import 'package:frontend/features/vehicles/screens/edit_vehicle_screen.dart';
import 'package:frontend/features/vehicles/screens/vehicle_detail_screen.dart';
import 'package:frontend/features/vehicles/screens/vehicles_screen.dart';
import 'package:frontend/features/settings/screens/settings_screen.dart';
import 'package:frontend/shared/widgets/app_shell.dart';

final appRouter = createAppRouter();

GoRouter createAppRouter({String initialLocation = '/vehicles'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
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
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
  ],
);
