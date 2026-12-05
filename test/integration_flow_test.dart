import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/core/router/app_router.dart';
import 'package:frontend/features/auth/models/auth_role.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/features/dashboard/models/dashboard_summary.dart';
import 'package:frontend/features/dashboard/models/document_expiry_summary.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';
import 'package:frontend/features/dashboard/repositories/dashboard_repository.dart';
import 'package:frontend/features/documents/models/document_type.dart';
import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/models/driver_query_params.dart';
import 'package:frontend/features/drivers/models/driver_status.dart';
import 'package:frontend/features/drivers/repositories/driver_repository.dart';
import 'package:frontend/features/maintenance/models/maintenance_query_params.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/repositories/maintenance_repository.dart';
import 'package:frontend/features/vehicles/models/assign_driver_request.dart';
import 'package:frontend/features/vehicles/models/create_vehicle_request.dart';
import 'package:frontend/features/vehicles/models/driver_summary.dart';
import 'package:frontend/features/vehicles/models/update_vehicle_request.dart';
import 'package:frontend/features/vehicles/models/update_vehicle_status_request.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_enums.dart';
import 'package:frontend/features/vehicles/models/vehicle_query_params.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/main.dart';
import 'package:frontend/shared/models/page_response.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _InMemoryFleetBackend {
  Vehicle vehicle = Vehicle(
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
  );

  final List<Driver> drivers = [
    Driver(
      id: 10,
      name: 'Rafiqul Islam',
      phone: '+880 1712-345678',
      email: 'rafiq@fleetora.com',
      licenseNumber: 'DL-2026-1001',
      licenseExpiryDate: DateTime(2028, 6, 30),
      address: 'Dhaka',
      status: DriverStatus.active,
    ),
  ];

  final List<VehicleDocument> documents = [
    VehicleDocument(
      id: 50,
      vehicleId: 1,
      documentType: DocumentType.insurance,
      fileName: 'insurance-2026.pdf',
      expiryDate: DateTime(2028, 1, 1),
      uploadedAt: DateTime(2026, 12, 1),
    ),
  ];

  final List<MaintenanceRecord> maintenance = [
    MaintenanceRecord(
      id: 70,
      vehicleId: 1,
      vehicleNumber: 'DM-GA-11-2041',
      maintenanceType: 'Oil Change',
      maintenanceDate: DateTime(2026, 12, 2),
      cost: 4500.50,
      workshop: 'Stark Auto',
      vendor: 'Navana Parts',
      notes: 'Synthetic oil',
    ),
  ];

  bool rejectAssignment = false;
  bool failStatusUpdate = false;
  int createVehicleCalls = 0;
}

class _FakeVehicleRepo extends Fake implements VehicleRepository {
  final _InMemoryFleetBackend db;

  _FakeVehicleRepo(this.db);

  @override
  Future<PageResponse<Vehicle>> getVehicles(VehicleQueryParams params) async {
    return PageResponse<Vehicle>(
      content: [db.vehicle],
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

  @override
  Future<Vehicle> getVehicleById(int id) async => db.vehicle;

  @override
  Future<Vehicle> createVehicle(CreateVehicleRequest request) async {
    db.createVehicleCalls++;
    db.vehicle = Vehicle(
      id: 2,
      vehicleNumber: request.vehicleNumber,
      vehicleType: request.vehicleType,
      brand: request.brand,
      model: request.model,
      manufacturingYear: request.manufacturingYear,
      color: request.color,
      fuelType: request.fuelType,
      seatingCapacity: request.seatingCapacity,
      driverName: request.driverName,
      driverPhone: request.driverPhone,
      status: VehicleStatus.active,
    );
    return db.vehicle;
  }

  @override
  Future<Vehicle> updateVehicle(int id, UpdateVehicleRequest request) async {
    db.vehicle = Vehicle(
      id: id,
      vehicleNumber: request.vehicleNumber,
      vehicleType: request.vehicleType,
      brand: request.brand,
      model: request.model,
      manufacturingYear: request.manufacturingYear,
      color: request.color,
      fuelType: request.fuelType,
      seatingCapacity: request.seatingCapacity,
      driver: db.vehicle.driver,
      driverName: request.driverName ?? db.vehicle.driverName,
      driverPhone: request.driverPhone ?? db.vehicle.driverPhone,
      status: db.vehicle.status,
    );
    return db.vehicle;
  }

  @override
  Future<Vehicle> updateVehicleStatus(
    int id,
    UpdateVehicleStatusRequest request,
  ) async {
    if (db.failStatusUpdate) {
      throw const ApiException(
        message: 'Vehicle not found with id: 1',
        statusCode: 404,
      );
    }
    db.vehicle = Vehicle(
      id: db.vehicle.id,
      vehicleNumber: db.vehicle.vehicleNumber,
      vehicleType: db.vehicle.vehicleType,
      brand: db.vehicle.brand,
      model: db.vehicle.model,
      manufacturingYear: db.vehicle.manufacturingYear,
      color: db.vehicle.color,
      fuelType: db.vehicle.fuelType,
      seatingCapacity: db.vehicle.seatingCapacity,
      driver: db.vehicle.driver,
      driverName: db.vehicle.driverName,
      driverPhone: db.vehicle.driverPhone,
      status: request.status,
    );
    return db.vehicle;
  }

  @override
  Future<Vehicle> assignDriver(
    int vehicleId,
    AssignDriverRequest request,
  ) async {
    if (db.rejectAssignment) {
      throw const ApiException(
        message: 'Cannot assign an inactive driver to a vehicle.',
        statusCode: 400,
      );
    }
    final driver = db.drivers.firstWhere((d) => d.id == request.driverId);
    db.vehicle = Vehicle(
      id: db.vehicle.id,
      vehicleNumber: db.vehicle.vehicleNumber,
      vehicleType: db.vehicle.vehicleType,
      brand: db.vehicle.brand,
      model: db.vehicle.model,
      manufacturingYear: db.vehicle.manufacturingYear,
      color: db.vehicle.color,
      fuelType: db.vehicle.fuelType,
      seatingCapacity: db.vehicle.seatingCapacity,
      driver: DriverSummary(
        id: driver.id,
        name: driver.name,
        phone: driver.phone,
        email: driver.email,
        licenseNumber: driver.licenseNumber,
        status: driver.status.value,
      ),
      driverName: driver.name,
      driverPhone: driver.phone,
      status: db.vehicle.status,
    );
    return db.vehicle;
  }

  @override
  Future<Vehicle> unassignDriver(int vehicleId) async {
    db.vehicle = Vehicle(
      id: db.vehicle.id,
      vehicleNumber: db.vehicle.vehicleNumber,
      vehicleType: db.vehicle.vehicleType,
      brand: db.vehicle.brand,
      model: db.vehicle.model,
      manufacturingYear: db.vehicle.manufacturingYear,
      color: db.vehicle.color,
      fuelType: db.vehicle.fuelType,
      seatingCapacity: db.vehicle.seatingCapacity,
      driver: null,
      driverName: null,
      driverPhone: null,
      status: db.vehicle.status,
    );
    return db.vehicle;
  }
}

class _FakeDriverRepo extends Fake implements DriverRepository {
  final _InMemoryFleetBackend db;

  _FakeDriverRepo(this.db);

  @override
  Future<PageResponse<Driver>> getDrivers(DriverQueryParams params) async {
    return PageResponse<Driver>(
      content: db.drivers,
      page: 0,
      size: params.size,
      totalElements: db.drivers.length,
      totalPages: 1,
      first: true,
      last: true,
      hasNext: false,
      hasPrevious: false,
    );
  }

  @override
  Future<Driver> getDriverById(int id) async =>
      db.drivers.firstWhere((d) => d.id == id);
}

class _FakeDocumentRepo extends Fake implements DocumentRepository {
  final _InMemoryFleetBackend db;

  _FakeDocumentRepo(this.db);

  @override
  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) async =>
      db.documents;
}

class _FakeMaintenanceRepo extends Fake implements MaintenanceRepository {
  final _InMemoryFleetBackend db;

  _FakeMaintenanceRepo(this.db);

  @override
  Future<PageResponse<MaintenanceRecord>> getVehicleMaintenanceHistory(
    int vehicleId,
    MaintenanceQueryParams params,
  ) async {
    return PageResponse<MaintenanceRecord>(
      content: db.maintenance,
      page: 0,
      size: params.size,
      totalElements: db.maintenance.length,
      totalPages: 1,
      first: true,
      last: true,
      hasNext: false,
      hasPrevious: false,
    );
  }
}

class _FakeDashboardRepo extends Fake implements DashboardRepository {
  final _InMemoryFleetBackend db;

  _FakeDashboardRepo(this.db);

  @override
  Future<DashboardSummary> getSummary() async {
    final active = db.vehicle.status == VehicleStatus.active ? 1 : 0;
    final maintenance = db.vehicle.status == VehicleStatus.maintenance ? 1 : 0;
    final inactive = db.vehicle.status == VehicleStatus.inactive ? 1 : 0;
    return DashboardSummary(
      totalVehicles: 1,
      activeVehicles: active,
      inactiveVehicles: inactive,
      maintenanceVehicles: maintenance,
      totalDrivers: db.drivers.length,
      activeDrivers: db.drivers.length,
      inactiveDrivers: 0,
      expiredDocuments: 0,
      expiringSoonDocuments: 0,
      totalMaintenanceRecords: db.maintenance.length,
      totalMaintenanceCost: 4500.50,
    );
  }

  @override
  Future<DocumentExpirySummary> getDocumentExpirySummary() async =>
      DocumentExpirySummary(
        expiredDocuments: 0,
        expiringSoonDocuments: 0,
        validDocuments: db.documents.length,
        totalDocumentsWithExpiry: db.documents.length,
        expiringWindowDays: 30,
      );

  @override
  Future<MaintenanceSummary> getMaintenanceSummary() async =>
      MaintenanceSummary(
        totalRecords: db.maintenance.length,
        totalCost: 4500.50,
        currentMonthRecords: db.maintenance.length,
        currentMonthCost: 4500.50,
        recentRecords: [
          RecentMaintenanceRecord(
            id: 70,
            vehicleId: 1,
            vehicleNumber: 'DM-GA-11-2041',
            maintenanceType: 'Oil Change',
            maintenanceDate: DateTime(2026, 12, 2),
            cost: 4500.50,
            workshop: 'Stark Auto',
            vendor: 'Navana Parts',
          ),
        ],
      );
}

class _FakeFileHelper implements DocumentFileHelper {
  @override
  Future<SelectedDocumentFile?> pickDocumentFile() async => null;

  @override
  Future<void> saveDownloadedBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {}

  @override
  Future<void> openPreviewBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {}
}

List<Override> _overridesFor(_InMemoryFleetBackend db) {
  return [
    authProvider.overrideWith(
      (ref) => AuthNotifier.seeded(
        ref.watch(authRepositoryProvider),
        ref.watch(authTokenStoreProvider),
        const AuthState.authenticated(
          AuthUser(
            id: 1,
            email: 'test@fleetora.local',
            role: AuthRole.admin,
            enabled: true,
          ),
        ),
      ),
    ),
    vehicleRepositoryProvider.overrideWithValue(_FakeVehicleRepo(db)),
    driverRepositoryProvider.overrideWithValue(_FakeDriverRepo(db)),
    documentRepositoryProvider.overrideWithValue(_FakeDocumentRepo(db)),
    maintenanceRepositoryProvider.overrideWithValue(_FakeMaintenanceRepo(db)),
    dashboardRepositoryProvider.overrideWithValue(_FakeDashboardRepo(db)),
    documentFileHelperProvider.overrideWithValue(_FakeFileHelper()),
  ];
}

void main() {
  group('Phase 7 integration flows', () {
    testWidgets(
      'creates a vehicle with a dynamically selected driver and retries assignment without duplicating the vehicle',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final db = _InMemoryFleetBackend()..rejectAssignment = true;
        await tester.pumpWidget(
          ProviderScope(
            overrides: _overridesFor(db),
            child: const FleetoraApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Vehicle').last);
        await tester.pumpAndSettle();
        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'DM-GA-22-2002');
        await tester.enterText(fields.at(1), 'Toyota');
        await tester.enterText(fields.at(2), 'Prius');

        await tester.tap(find.text('Select vehicle type'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Car').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select fuel type'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Octane').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('No driver assigned'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Rafiqul Islam').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Vehicle'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Vehicle created, but driver assignment failed'),
          findsOneWidget,
        );
        expect(db.createVehicleCalls, 1);

        db.rejectAssignment = false;
        await tester.tap(find.text('Save Vehicle'));
        await tester.pumpAndSettle();

        expect(db.createVehicleCalls, 1);
        expect(db.vehicle.driver?.id, 10);
        expect(find.text('DM-GA-22-2002'), findsOneWidget);

        await tester.tap(find.byIcon(LucideIcons.pencil).first);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Rafiqul Islam · +880 1712-345678'),
          findsOneWidget,
        );
        await tester.tap(find.text('Remove assignment'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();
        expect(db.vehicle.driver, isNull);
      },
    );

    testWidgets(
      'updates vehicle status and assigns/unassigns driver across VehicleDetail, Vehicles, and Dashboard',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final db = _InMemoryFleetBackend();

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overridesFor(db),
            child: const FleetoraApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Row actions stay independent from the row-level navigation target.
        await tester.ensureVisible(find.byIcon(LucideIcons.pencil).first);
        await tester.tap(find.byIcon(LucideIcons.pencil).first);
        await tester.pumpAndSettle();
        expect(find.text('Save Changes'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // Clicking the vehicle row opens its details.
        await tester.tap(find.text('DM-GA-11-2041').first);
        await tester.pumpAndSettle();

        expect(find.text('Vehicle Documents'), findsOneWidget);
        expect(find.text('Maintenance History'), findsOneWidget);
        expect(find.text('insurance-2026.pdf'), findsOneWidget);
        expect(find.text('BDT 4,500.50'), findsWidgets);
        expect(find.text('Unassigned'), findsOneWidget);

        // Assign driver (400 error first, then success)
        db.rejectAssignment = true;
        await tester.tap(find.text('Assign Driver'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Select an active driver'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Rafiqul Islam').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Assign'));
        await tester.pumpAndSettle();
        expect(
          find.text('Cannot assign an inactive driver to a vehicle.'),
          findsOneWidget,
        );

        db.rejectAssignment = false;
        await tester.tap(find.text('Assign'));
        await tester.pumpAndSettle();

        expect(find.text('Rafiqul Islam'), findsOneWidget);
        expect(find.text('DL-2026-1001'), findsOneWidget);
        expect(find.text('Change Driver'), findsOneWidget);

        // Change vehicle status to Maintenance
        await tester.tap(find.text('Status: Active'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Maintenance').last);
        await tester.pumpAndSettle();

        expect(find.text('Status: Maintenance'), findsOneWidget);

        // Navigate back to Vehicles list and verify updated driver & status
        await tester.tap(find.text('Vehicles').first);
        await tester.pumpAndSettle();
        expect(find.text('Rafiqul Islam'), findsOneWidget);
        expect(find.text('Maintenance'), findsOneWidget);

        // Navigate to Dashboard and verify Maintenance count updated
        await tester.tap(find.text('Dashboard'));
        await tester.pumpAndSettle();
        expect(find.text('Under Maintenance'), findsOneWidget);
        expect(find.text('Recent Maintenance'), findsOneWidget);

        // Unassign driver from Vehicle Details
        await tester.tap(find.text('View Vehicles'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byIcon(LucideIcons.eye).first);
        await tester.tap(find.byIcon(LucideIcons.eye).first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Change Driver'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Unassign'));
        await tester.pumpAndSettle();

        expect(find.text('Unassigned'), findsOneWidget);
      },
    );

    testWidgets(
      'deep-linking to /vehicles/1/edit loads vehicle without route extra',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final db = _InMemoryFleetBackend();
        final router = createAppRouter(initialLocation: '/vehicles/1/edit');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: _overridesFor(db),
            child: FleetoraApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Edit Vehicle'), findsWidgets);
        expect(find.text('Save Changes'), findsOneWidget);
        expect(find.text('DM-GA-11-2041'), findsWidgets);
      },
    );

    testWidgets(
      'renders Vehicles, Drivers, VehicleDetail, and Settings cleanly across tablet and mobile viewports without overflow',
      (tester) async {
        final db = _InMemoryFleetBackend();

        for (final size in const [Size(820, 900), Size(390, 844)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final router = createAppRouter(initialLocation: '/vehicles');
          addTearDown(router.dispose);

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(size),
              overrides: _overridesFor(db),
              child: FleetoraApp(router: router),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          router.go('/vehicles/1');
          await tester.pumpAndSettle();
          expect(find.text('Vehicle Documents'), findsOneWidget);
          expect(find.text('Maintenance History'), findsOneWidget);
          expect(tester.takeException(), isNull);

          router.go('/drivers');
          await tester.pumpAndSettle();
          expect(find.text('Rafiqul Islam'), findsOneWidget);
          expect(tester.takeException(), isNull);

          router.go('/settings');
          await tester.pumpAndSettle();
          expect(find.text('API Configuration'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
