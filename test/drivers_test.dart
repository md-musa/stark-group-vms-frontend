import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/auth/models/auth_role.dart';
import 'package:frontend/features/auth/models/auth_user.dart';
import 'package:frontend/features/auth/providers/auth_providers.dart';
import 'package:frontend/features/drivers/models/create_driver_request.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/models/driver_query_params.dart';
import 'package:frontend/features/drivers/models/driver_status.dart';
import 'package:frontend/features/drivers/models/update_driver_request.dart';
import 'package:frontend/features/drivers/repositories/driver_repository.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_query_params.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/main.dart';
import 'package:frontend/shared/models/page_response.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastOptions;
  List<int>? lastBodyBytes;

  _RecordingAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      final bytes = <int>[];
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
      lastBodyBytes = bytes;
    } else {
      lastBodyBytes = null;
    }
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

class _MockDriverRepository extends Fake implements DriverRepository {
  List<Driver> seedDrivers = [];
  DriverQueryParams? lastQueryParams;
  CreateDriverRequest? lastCreatedRequest;
  UpdateDriverRequest? lastUpdatedRequest;
  int? lastUpdatedId;
  int? lastDeletedId;
  bool shouldThrowDuplicateLicense = false;
  bool shouldThrowDriverInUse = false;

  @override
  Future<PageResponse<Driver>> getDrivers(DriverQueryParams params) async {
    lastQueryParams = params;
    var filtered = seedDrivers.where((d) {
      if (params.status != null && d.status != params.status) return false;
      if (params.search != null && params.search!.trim().isNotEmpty) {
        final q = params.search!.trim().toLowerCase();
        return d.name.toLowerCase().contains(q) ||
            d.phone.toLowerCase().contains(q) ||
            (d.email?.toLowerCase().contains(q) ?? false) ||
            d.licenseNumber.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return PageResponse<Driver>(
      content: filtered,
      page: params.page,
      size: params.size,
      totalElements: filtered.length,
      totalPages: filtered.isEmpty ? 0 : 1,
      first: params.page == 0,
      last: true,
      hasNext: false,
      hasPrevious: params.page > 0,
    );
  }

  @override
  Future<Driver> getDriverById(int id) async {
    return seedDrivers.firstWhere(
      (d) => d.id == id,
      orElse: () => throw const ApiException(
        message: 'Driver not found',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<Driver> createDriver(CreateDriverRequest request) async {
    lastCreatedRequest = request;
    if (shouldThrowDuplicateLicense) {
      throw const ApiException(
        message: 'A driver with this license number already exists.',
        statusCode: 409,
      );
    }
    final created = Driver(
      id: 99,
      name: request.name,
      phone: request.phone,
      email: request.email,
      licenseNumber: request.licenseNumber.toLowerCase(),
      licenseExpiryDate: request.licenseExpiryDate,
      address: request.address,
      status: DriverStatus.active,
      createdAt: DateTime(2026, 12, 3),
      updatedAt: DateTime(2026, 12, 3),
    );
    seedDrivers.add(created);
    return created;
  }

  @override
  Future<Driver> updateDriver(int id, UpdateDriverRequest request) async {
    lastUpdatedId = id;
    lastUpdatedRequest = request;
    if (shouldThrowDuplicateLicense) {
      throw const ApiException(
        message: 'A driver with this license number already exists.',
        statusCode: 409,
      );
    }
    final updated = Driver(
      id: id,
      name: request.name,
      phone: request.phone,
      email: request.email,
      licenseNumber: request.licenseNumber.toLowerCase(),
      licenseExpiryDate: request.licenseExpiryDate,
      address: request.address,
      status: request.status ?? DriverStatus.active,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 3),
    );
    seedDrivers = seedDrivers.map((d) => d.id == id ? updated : d).toList();
    return updated;
  }

  @override
  Future<void> deleteDriver(int id) async {
    lastDeletedId = id;
    if (shouldThrowDriverInUse) {
      throw const ApiException(
        message: 'Cannot delete driver because the driver is currently assigned to a vehicle.',
        statusCode: 409,
      );
    }
    seedDrivers.removeWhere((d) => d.id == id);
  }
}

Map<String, dynamic> _driverJson({int id = 1, String status = 'ACTIVE'}) {
  return {
    'id': id,
    'name': 'Rafiqul Islam',
    'phone': '+880 1712-345678',
    'email': 'rafiq@starkgroup.com',
    'licenseNumber': 'dl-2024-98123',
    'licenseExpiryDate': '2028-06-30',
    'address': 'Banani, Dhaka',
    'status': status,
    'createdAt': '2026-12-01T10:00:00',
    'updatedAt': '2026-12-02T12:00:00',
  };
}

Driver _sampleDriver({int id = 1}) {
  return Driver(
    id: id,
    name: 'Rafiqul Islam',
    phone: '+880 1712-345678',
    email: 'rafiq@starkgroup.com',
    licenseNumber: 'dl-2024-98123',
    licenseExpiryDate: DateTime(2028, 6, 30),
    address: 'Banani, Dhaka',
    status: DriverStatus.active,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 2),
  );
}

void main() {
  group('Driver models', () {
    test('DriverStatus parses backend values safely', () {
      expect(DriverStatus.fromString('ACTIVE'), DriverStatus.active);
      expect(DriverStatus.fromString('inactive'), DriverStatus.inactive);
      expect(DriverStatus.fromString(null), DriverStatus.active);
      expect(DriverStatus.fromString('UNKNOWN'), DriverStatus.active);
    });

    test('Driver.fromJson and toJson serialize all fields', () {
      final driver = Driver.fromJson(_driverJson());

      expect(driver.id, 1);
      expect(driver.name, 'Rafiqul Islam');
      expect(driver.phone, '+880 1712-345678');
      expect(driver.email, 'rafiq@starkgroup.com');
      expect(driver.licenseNumber, 'dl-2024-98123');
      expect(driver.licenseExpiryDate, DateTime(2028, 6, 30));
      expect(driver.address, 'Banani, Dhaka');
      expect(driver.status, DriverStatus.active);

      final json = driver.toJson();
      expect(json['licenseExpiryDate'], '2028-06-30');
      expect(json['status'], 'ACTIVE');
    });

    test('CreateDriverRequest and UpdateDriverRequest serialize properly', () {
      final createReq = CreateDriverRequest(
        name: '  Kamal  ',
        phone: ' 01700000001 ',
        email: '',
        licenseNumber: ' DL-100 ',
        licenseExpiryDate: DateTime(2027, 5, 1),
        address: '   ',
      );
      final createJson = createReq.toJson();
      expect(createJson['name'], 'Kamal');
      expect(createJson['phone'], '01700000001');
      expect(createJson.containsKey('email'), isFalse);
      expect(createJson.containsKey('address'), isFalse);
      expect(createJson['licenseExpiryDate'], '2027-05-01');

      final updateReq = UpdateDriverRequest(
        name: 'Kamal',
        phone: '01700000001',
        licenseNumber: 'DL-100',
        status: DriverStatus.inactive,
      );
      expect(updateReq.toJson()['status'], 'INACTIVE');
    });
  });

  group('DriverRepository', () {
    test(
      'supports list, getById, create, update, and delete endpoints',
      () async {
        final adapter = _RecordingAdapter((options) async {
          if (options.method == 'GET' && options.path == '/api/drivers') {
            return ResponseBody.fromString(
              jsonEncode({
                'content': [_driverJson()],
                'page': 0,
                'size': 10,
                'totalElements': 1,
                'totalPages': 1,
                'first': true,
                'last': true,
                'hasNext': false,
                'hasPrevious': false,
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'DELETE' && options.path == '/api/drivers/1') {
            return ResponseBody.fromString('', 204);
          }
          return ResponseBody.fromString(
            jsonEncode(_driverJson()),
            options.method == 'POST' ? 201 : 200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
        dio.httpClientAdapter = adapter;
        final repo = DriverRepository(ApiClient(dio));

        final page = await repo.getDrivers(
          const DriverQueryParams(
            search: 'Rafiq',
            status: DriverStatus.active,
            sortBy: 'name',
            direction: 'ASC',
          ),
        );
        expect(page.content, hasLength(1));
        expect(adapter.lastOptions?.queryParameters['search'], 'Rafiq');
        expect(adapter.lastOptions?.queryParameters['status'], 'ACTIVE');
        expect(adapter.lastOptions?.queryParameters['sortBy'], 'name');
        expect(adapter.lastOptions?.queryParameters['direction'], 'ASC');

        final byId = await repo.getDriverById(1);
        expect(byId.id, 1);

        await repo.createDriver(
          const CreateDriverRequest(
            name: 'Rafiqul Islam',
            phone: '+880 1712-345678',
            licenseNumber: 'DL-2024-98123',
          ),
        );
        expect(adapter.lastOptions?.method, 'POST');
        expect(adapter.lastOptions?.path, '/api/drivers');

        await repo.updateDriver(
          1,
          const UpdateDriverRequest(
            name: 'Rafiqul Islam',
            phone: '+880 1712-345678',
            licenseNumber: 'DL-2024-98123',
            status: DriverStatus.inactive,
          ),
        );
        expect(adapter.lastOptions?.method, 'PUT');
        expect(adapter.lastOptions?.path, '/api/drivers/1');
        expect(
          jsonDecode(utf8.decode(adapter.lastBodyBytes!))['status'],
          'INACTIVE',
        );

        await repo.deleteDriver(1);
        expect(adapter.lastOptions?.method, 'DELETE');
        expect(adapter.lastOptions?.path, '/api/drivers/1');
      },
    );

    test(
      'surfaces 409 Conflict ApiException when deleting assigned driver',
      () async {
        final adapter = _RecordingAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'status': 409,
              'error': 'Conflict',
              'message': 'Cannot delete driver because the driver is currently assigned to a vehicle.',
            }),
            409,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
        dio.httpClientAdapter = adapter;
        final repo = DriverRepository(ApiClient(dio));

        expect(
          () => repo.deleteDriver(1),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 409)
                .having(
                  (e) => e.message,
                  'message',
                  'Cannot delete driver because the driver is currently assigned to a vehicle.',
                ),
          ),
        );
      },
    );
  });

  group('Drivers UI & Navigation', () {
    testWidgets(
      'navigates to /drivers, displays drivers, and supports view detail screen',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDrivers = _MockDriverRepository()
          ..seedDrivers = [_sampleDriver()];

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
              driverRepositoryProvider.overrideWithValue(mockDrivers),
            ],
            child: const StarkGroupVmsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Drivers'));
        await tester.pumpAndSettle();

        expect(find.text('Rafiqul Islam'), findsOneWidget);
        expect(find.text('DL-2024-98123'), findsOneWidget);

        await tester.ensureVisible(find.byIcon(LucideIcons.eye).first);
        await tester.tap(find.byIcon(LucideIcons.eye).first);
        await tester.pumpAndSettle();

        expect(find.text('Contact Information'), findsOneWidget);
        expect(find.text('License & Record'), findsOneWidget);
        expect(find.text('Banani, Dhaka'), findsOneWidget);
        expect(find.text('Valid'), findsOneWidget);
      },
    );

    testWidgets(
      'Add Driver validates fields, handles 409 conflict, and creates driver',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDrivers = _MockDriverRepository()
          ..shouldThrowDuplicateLicense = true;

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
              driverRepositoryProvider.overrideWithValue(mockDrivers),
            ],
            child: const StarkGroupVmsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Drivers'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Driver').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Driver'));
        await tester.pumpAndSettle();

        expect(find.text('Driver name is required'), findsOneWidget);
        expect(find.text('Phone number is required'), findsOneWidget);
        expect(find.text('License number is required'), findsOneWidget);

        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Hasan Mahmud');
        await tester.enterText(fields.at(1), '+880 1811-000111');
        await tester.enterText(fields.at(2), 'hasan@starkgroup.com');
        await tester.enterText(fields.at(3), 'Dhaka');
        await tester.enterText(fields.at(4), 'DL-2026-001');
        await tester.enterText(fields.at(5), '2029-01-15');

        await tester.tap(find.text('Save Driver'));
        await tester.pumpAndSettle();

        expect(
          find.text('A driver with this license number already exists.'),
          findsWidgets,
        );

        mockDrivers.shouldThrowDuplicateLicense = false;
        await tester.tap(find.text('Save Driver'));
        await tester.pumpAndSettle();

        expect(mockDrivers.lastCreatedRequest, isNotNull);
        expect(mockDrivers.lastCreatedRequest!.name, 'Hasan Mahmud');
        expect(
          mockDrivers.lastCreatedRequest!.licenseExpiryDate,
          DateTime(2029, 1, 15),
        );
        expect(find.text('Hasan Mahmud'), findsOneWidget);
      },
    );

    testWidgets('Edit Driver dialog updates driver including status', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockDrivers = _MockDriverRepository()
        ..seedDrivers = [_sampleDriver()];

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
            driverRepositoryProvider.overrideWithValue(mockDrivers),
          ],
          child: const StarkGroupVmsApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Drivers'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byIcon(LucideIcons.pencil).first);
      await tester.tap(find.byIcon(LucideIcons.pencil).first);
      await tester.pumpAndSettle();

      expect(find.text('Edit Driver (Rafiqul Islam)'), findsOneWidget);
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(mockDrivers.lastUpdatedId, 1);
      expect(mockDrivers.lastUpdatedRequest, isNotNull);
    });

    testWidgets(
      'Delete Driver shows 409 conflict message when driver is assigned, then deletes when unassigned',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDrivers = _MockDriverRepository()
          ..seedDrivers = [_sampleDriver()]
          ..shouldThrowDriverInUse = true;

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
              driverRepositoryProvider.overrideWithValue(mockDrivers),
            ],
            child: const StarkGroupVmsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Drivers'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byIcon(LucideIcons.trash2).first);
        await tester.tap(find.byIcon(LucideIcons.trash2).first);
        await tester.pumpAndSettle();

        expect(find.text('Delete Driver'), findsOneWidget);

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(find.text('Driver Assigned to Vehicle'), findsOneWidget);
        expect(
          find.text(
            'Cannot delete driver because the driver is currently assigned to a vehicle.',
          ),
          findsOneWidget,
        );

        mockDrivers.shouldThrowDriverInUse = false;
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(mockDrivers.lastDeletedId, 1);
        expect(mockDrivers.seedDrivers, isEmpty);
      },
    );
  });
}
