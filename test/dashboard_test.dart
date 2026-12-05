import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/auth/models/auth_role.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/features/dashboard/models/dashboard_summary.dart';
import 'package:frontend/features/dashboard/models/document_expiry_summary.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';
import 'package:frontend/features/dashboard/repositories/dashboard_repository.dart';
import 'package:frontend/features/dashboard/screens/dashboard_screen.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_query_params.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/main.dart';
import 'package:frontend/shared/models/page_response.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<String> requestedPaths = [];

  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requestedPaths.add(options.path);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _StubVehicleRepository extends Fake implements VehicleRepository {
  @override
  Future<PageResponse<Vehicle>> getVehicles(VehicleQueryParams params) async {
    return PageResponse<Vehicle>.empty();
  }
}

class _MockDashboardRepository extends Fake implements DashboardRepository {
  DashboardSummary summaryResult = const DashboardSummary(
    totalVehicles: 12,
    activeVehicles: 8,
    inactiveVehicles: 2,
    maintenanceVehicles: 2,
    totalDrivers: 9,
    activeDrivers: 7,
    inactiveDrivers: 2,
    expiredDocuments: 1,
    expiringSoonDocuments: 3,
    totalMaintenanceRecords: 14,
    totalMaintenanceCost: 45250.5,
  );

  DocumentExpirySummary expiryResult = DocumentExpirySummary(
    expiredDocuments: 1,
    expiringSoonDocuments: 3,
    validDocuments: 18,
    totalDocumentsWithExpiry: 22,
    expiringWindowDays: 30,
    windowStartDate: DateTime(2026, 12, 3),
    windowEndDate: DateTime(2027, 1, 2),
  );

  MaintenanceSummary maintenanceResult = MaintenanceSummary(
    totalRecords: 14,
    totalCost: 45250.5,
    currentMonthRecords: 3,
    currentMonthCost: 8500.0,
    currentMonthStart: DateTime(2026, 12, 1),
    currentMonthEnd: DateTime(2026, 12, 31),
    recentRecords: [
      for (int i = 1; i <= 5; i++)
        RecentMaintenanceRecord(
          id: i,
          vehicleId: 10 + i,
          vehicleNumber: 'DM-GA-11-200$i',
          maintenanceType: 'Service #$i',
          maintenanceDate: DateTime(2026, 12, i),
          cost: 1500.0 * i,
          workshop: 'AutoCare $i',
          vendor: 'Vendor $i',
        ),
    ],
  );

  bool failSummary = false;
  bool failExpiry = false;
  bool failMaintenance = false;

  Completer<DashboardSummary>? pendingSummary;
  Completer<DocumentExpirySummary>? pendingExpiry;
  Completer<MaintenanceSummary>? pendingMaintenance;

  int summaryCalls = 0;
  int expiryCalls = 0;
  int maintenanceCalls = 0;

  @override
  Future<DashboardSummary> getSummary() async {
    summaryCalls++;
    if (pendingSummary != null) {
      return pendingSummary!.future;
    }
    if (failSummary) {
      throw const ApiException(
        message: 'Summary service unavailable',
        statusCode: 503,
      );
    }
    return summaryResult;
  }

  @override
  Future<DocumentExpirySummary> getDocumentExpirySummary() async {
    expiryCalls++;
    if (pendingExpiry != null) {
      return pendingExpiry!.future;
    }
    if (failExpiry) {
      throw const ApiException(
        message: 'Document expiry service unavailable',
        statusCode: 503,
      );
    }
    return expiryResult;
  }

  @override
  Future<MaintenanceSummary> getMaintenanceSummary() async {
    maintenanceCalls++;
    if (pendingMaintenance != null) {
      return pendingMaintenance!.future;
    }
    if (failMaintenance) {
      throw const ApiException(
        message: 'Maintenance service unavailable',
        statusCode: 503,
      );
    }
    return maintenanceResult;
  }
}

void main() {
  group('Dashboard models', () {
    test('DashboardSummary.fromJson parses all fields accurately', () {
      final summary = DashboardSummary.fromJson({
        'totalVehicles': 15,
        'activeVehicles': 10,
        'inactiveVehicles': 2,
        'maintenanceVehicles': 3,
        'totalDrivers': 11,
        'activeDrivers': 9,
        'inactiveDrivers': 2,
        'expiredDocuments': 1,
        'expiringSoonDocuments': 4,
        'totalMaintenanceRecords': 20,
        'totalMaintenanceCost': 98765.45,
      });

      expect(summary.totalVehicles, 15);
      expect(summary.activeVehicles, 10);
      expect(summary.inactiveVehicles, 2);
      expect(summary.maintenanceVehicles, 3);
      expect(summary.totalDrivers, 11);
      expect(summary.activeDrivers, 9);
      expect(summary.inactiveDrivers, 2);
      expect(summary.expiredDocuments, 1);
      expect(summary.expiringSoonDocuments, 4);
      expect(summary.totalMaintenanceRecords, 20);
      expect(summary.totalMaintenanceCost, 98765.45);
    });

    test('DocumentExpirySummary.fromJson parses counts and dates', () {
      final expiry = DocumentExpirySummary.fromJson({
        'expiredDocuments': 2,
        'expiringSoonDocuments': 5,
        'validDocuments': 12,
        'totalDocumentsWithExpiry': 19,
        'expiringWindowDays': 30,
        'windowStartDate': '2026-12-03',
        'windowEndDate': '2027-01-02',
      });

      expect(expiry.expiredDocuments, 2);
      expect(expiry.expiringSoonDocuments, 5);
      expect(expiry.validDocuments, 12);
      expect(expiry.totalDocumentsWithExpiry, 19);
      expect(expiry.expiringWindowDays, 30);
      expect(expiry.windowStartDate, DateTime(2026, 12, 3));
      expect(expiry.windowEndDate, DateTime(2027, 1, 2));
    });

    test('MaintenanceSummary.fromJson parses totals and recentRecords', () {
      final maintenance = MaintenanceSummary.fromJson({
        'totalRecords': 8,
        'totalCost': 12000,
        'currentMonthRecords': 2,
        'currentMonthCost': 3500.75,
        'currentMonthStart': '2026-12-01',
        'currentMonthEnd': '2026-12-31',
        'recentRecords': [
          {
            'id': 4,
            'vehicleId': 9,
            'vehicleNumber': 'DM-GA-11-2041',
            'maintenanceType': 'Oil Change',
            'maintenanceDate': '2026-12-02',
            'cost': 2500.5,
            'workshop': 'City Garage',
            'vendor': null,
            'notes': 'Synthetic oil',
            'createdAt': '2026-12-02T11:30:00',
          },
        ],
      });

      expect(maintenance.totalRecords, 8);
      expect(maintenance.totalCost, 12000.0);
      expect(maintenance.currentMonthRecords, 2);
      expect(maintenance.currentMonthCost, 3500.75);
      expect(maintenance.recentRecords, hasLength(1));
      expect(maintenance.recentRecords.first.vehicleNumber, 'DM-GA-11-2041');
      expect(maintenance.recentRecords.first.maintenanceType, 'Oil Change');
      expect(maintenance.recentRecords.first.workshop, 'City Garage');
      expect(maintenance.recentRecords.first.vendor, isNull);
    });
  });

  group('DashboardRepository', () {
    test(
      'fetches summary, document expiry, and maintenance endpoints',
      () async {
        final adapter = _FakeHttpAdapter((options) async {
          final payload = switch (options.path) {
            AppConfig.dashboardSummaryEndpoint => {
              'totalVehicles': 5,
              'activeVehicles': 4,
              'inactiveVehicles': 1,
              'maintenanceVehicles': 0,
              'totalDrivers': 3,
              'activeDrivers': 3,
              'inactiveDrivers': 0,
              'expiredDocuments': 0,
              'expiringSoonDocuments': 1,
              'totalMaintenanceRecords': 2,
              'totalMaintenanceCost': 1500.0,
            },
            AppConfig.dashboardDocumentExpiryEndpoint => {
              'expiredDocuments': 0,
              'expiringSoonDocuments': 1,
              'validDocuments': 4,
              'totalDocumentsWithExpiry': 5,
              'expiringWindowDays': 30,
              'windowStartDate': '2026-12-03',
              'windowEndDate': '2027-01-02',
            },
            AppConfig.dashboardMaintenanceEndpoint => {
              'totalRecords': 2,
              'totalCost': 1500.0,
              'currentMonthRecords': 1,
              'currentMonthCost': 500.0,
              'currentMonthStart': '2026-12-01',
              'currentMonthEnd': '2026-12-31',
              'recentRecords': [],
            },
            _ => throw StateError('Unexpected path: ${options.path}'),
          };

          return ResponseBody.fromString(
            jsonEncode(payload),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
        dio.httpClientAdapter = adapter;
        final repo = DashboardRepository(ApiClient(dio));

        final summary = await repo.getSummary();
        final expiry = await repo.getDocumentExpirySummary();
        final maintenance = await repo.getMaintenanceSummary();

        expect(adapter.requestedPaths, [
          '/api/dashboard/summary',
          '/api/dashboard/documents/expiry',
          '/api/dashboard/maintenance',
        ]);
        expect(summary.totalVehicles, 5);
        expect(expiry.validDocuments, 4);
        expect(maintenance.currentMonthCost, 500.0);
      },
    );
  });

  group('DashboardScreen UI & Navigation', () {
    testWidgets(
      'navigates to /dashboard from sidebar and displays all dashboard sections',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDashboard = _MockDashboardRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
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
              vehicleRepositoryProvider.overrideWithValue(
                _StubVehicleRepository(),
              ),
              dashboardRepositoryProvider.overrideWithValue(mockDashboard),
            ],
            child: const StarkGroupVmsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dashboard'));
        await tester.pumpAndSettle();

        expect(find.text('Fleet Overview'), findsOneWidget);
        expect(find.text('Drivers Overview'), findsOneWidget);
        expect(find.text('Document Compliance'), findsOneWidget);
        expect(find.text('Maintenance Summary'), findsOneWidget);
        expect(find.text('Recent Maintenance'), findsOneWidget);

        expect(find.text('12'), findsWidgets);
        expect(find.text('18'), findsWidgets);
        expect(find.text('BDT 45,250.50'), findsWidgets);
        expect(find.text('BDT 8,500.00'), findsWidgets);
        expect(find.text('DM-GA-11-2001'), findsOneWidget);
        expect(find.text('DM-GA-11-2005'), findsOneWidget);
        expect(find.text('Service #5'), findsOneWidget);
      },
    );

    testWidgets('shows loading indicators while dashboard APIs are pending', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockDashboard = _MockDashboardRepository()
        ..pendingSummary = Completer<DashboardSummary>()
        ..pendingExpiry = Completer<DocumentExpirySummary>()
        ..pendingMaintenance = Completer<MaintenanceSummary>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(mockDashboard),
          ],
          child: ShadApp(
            theme: AppTheme.light,
            home: const Scaffold(body: DashboardScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Loading fleet summary...'), findsOneWidget);
      expect(find.text('Loading document expiry status...'), findsOneWidget);
      expect(find.text('Loading maintenance summary...'), findsOneWidget);
      expect(find.text('Loading recent maintenance...'), findsOneWidget);
    });

    testWidgets(
      'isolates partial API failure and retries failed section without hiding others',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDashboard = _MockDashboardRepository()..failExpiry = true;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dashboardRepositoryProvider.overrideWithValue(mockDashboard),
            ],
            child: ShadApp(
              theme: AppTheme.light,
              home: const Scaffold(body: DashboardScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Fleet, Drivers, and Maintenance sections remain visible
        expect(find.text('Total Vehicles'), findsOneWidget);
        expect(find.text('Total Drivers'), findsOneWidget);
        expect(find.text('DM-GA-11-2001'), findsOneWidget);

        // Document Compliance section displays isolated error + Retry
        expect(
          find.text('Failed to load document expiry status'),
          findsOneWidget,
        );
        expect(
          find.text('Document expiry service unavailable'),
          findsOneWidget,
        );
        expect(find.text('Retry'), findsOneWidget);

        mockDashboard.failExpiry = false;
        await tester.ensureVisible(find.text('Retry'));
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.text('Valid Documents'), findsOneWidget);
        expect(find.text('18'), findsWidgets);
      },
    );

    testWidgets('shows empty states and triggers refresh for all sections', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockDashboard = _MockDashboardRepository()
        ..summaryResult = const DashboardSummary(
          totalVehicles: 0,
          activeVehicles: 0,
          inactiveVehicles: 0,
          maintenanceVehicles: 0,
          totalDrivers: 0,
          activeDrivers: 0,
          inactiveDrivers: 0,
          expiredDocuments: 0,
          expiringSoonDocuments: 0,
          totalMaintenanceRecords: 0,
          totalMaintenanceCost: 0,
        )
        ..expiryResult = const DocumentExpirySummary(
          expiredDocuments: 0,
          expiringSoonDocuments: 0,
          validDocuments: 0,
          totalDocumentsWithExpiry: 0,
          expiringWindowDays: 30,
        )
        ..maintenanceResult = const MaintenanceSummary(
          totalRecords: 0,
          totalCost: 0,
          currentMonthRecords: 0,
          currentMonthCost: 0,
          recentRecords: [],
        );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(mockDashboard),
          ],
          child: ShadApp(
            theme: AppTheme.light,
            home: const Scaffold(body: DashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No maintenance records yet'), findsOneWidget);
      expect(
        find.text('No vehicles registered in the fleet yet.'),
        findsOneWidget,
      );
      expect(find.text('No drivers have been added yet.'), findsOneWidget);
      expect(
        find.text('No vehicle documents with expiry dates tracked yet.'),
        findsOneWidget,
      );

      final prevSummaryCalls = mockDashboard.summaryCalls;
      final prevExpiryCalls = mockDashboard.expiryCalls;
      final prevMaintenanceCalls = mockDashboard.maintenanceCalls;

      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();

      expect(mockDashboard.summaryCalls, greaterThan(prevSummaryCalls));
      expect(mockDashboard.expiryCalls, greaterThan(prevExpiryCalls));
      expect(mockDashboard.maintenanceCalls, greaterThan(prevMaintenanceCalls));
    });

    testWidgets('renders cleanly on narrow mobile viewport without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockDashboard = _MockDashboardRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWithValue(mockDashboard),
          ],
          child: ShadApp(
            theme: AppTheme.light,
            home: const Scaffold(body: DashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Fleet Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
