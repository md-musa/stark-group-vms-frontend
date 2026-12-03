import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/vehicles/models/assign_driver_request.dart';
import 'package:frontend/features/vehicles/models/update_vehicle_status_request.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_enums.dart';
import 'package:frontend/features/vehicles/repositories/vehicle_repository.dart';
import 'package:frontend/features/vehicles/widgets/vehicle_status_badge.dart';
import 'package:frontend/shared/models/page_response.dart';
import 'package:frontend/shared/widgets/app_pagination_bar.dart';
import 'package:frontend/shared/widgets/app_state_views.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  )
  handler;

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
      final collected = <int>[];
      await for (final chunk in requestStream) {
        collected.addAll(chunk);
      }
      lastBodyBytes = collected;
    } else {
      lastBodyBytes = null;
    }
    return handler(options, requestStream);
  }

  @override
  void close({bool force = false}) {}
}

Dio _buildTestDio(_RecordingAdapter adapter) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
  dio.httpClientAdapter = adapter;
  return dio;
}

Map<String, dynamic> _vehicleJson({Map<String, dynamic>? driver}) {
  return {
    'id': 7,
    'vehicleNumber': 'DM-GA-11-2041',
    'vehicleType': 'CAR',
    'brand': 'Toyota',
    'model': 'Corolla',
    'manufacturingYear': 2022,
    'color': 'White',
    'fuelType': 'PETROL',
    'seatingCapacity': 5,
    'driverName': 'Rafiqul Islam',
    'driverPhone': '+880 1712-345678',
    'driver': driver,
    'status': 'ACTIVE',
    'createdAt': '2026-01-10T10:00:00',
    'updatedAt': '2026-01-10T10:00:00',
  };
}

Widget _wrapWithShadApp(Widget child) {
  return ShadApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  group('VehicleStatus enum', () {
    test('parses backend enum values and handles unknown/null safely', () {
      expect(VehicleStatus.fromString('ACTIVE'), VehicleStatus.active);
      expect(VehicleStatus.fromString('active'), VehicleStatus.active);
      expect(
        VehicleStatus.fromString('MAINTENANCE'),
        VehicleStatus.maintenance,
      );
      expect(VehicleStatus.fromString('INACTIVE'), VehicleStatus.inactive);
      expect(VehicleStatus.fromString('UNKNOWN'), VehicleStatus.active);
      expect(VehicleStatus.fromString(null), VehicleStatus.active);
    });

    test('exposes backend serialization values and user-friendly labels', () {
      expect(VehicleStatus.values.map((e) => e.value).toList(), [
        'ACTIVE',
        'MAINTENANCE',
        'INACTIVE',
      ]);
      expect(VehicleStatus.active.label, 'Active');
      expect(VehicleStatus.maintenance.label, 'Maintenance');
      expect(VehicleStatus.inactive.label, 'Inactive');
    });
  });

  group('Vehicle model & DriverSummary', () {
    test('parses vehicle JSON with assigned driver', () {
      final vehicle = Vehicle.fromJson(
        _vehicleJson(
          driver: {
            'id': 12,
            'name': 'Rafiqul Islam',
            'phone': '+880 1712-345678',
            'email': 'rafiq@starkgroup.com',
            'licenseNumber': 'dl-10023',
            'status': 'ACTIVE',
          },
        ),
      );

      expect(vehicle.status, VehicleStatus.active);
      expect(vehicle.driver, isNotNull);
      expect(vehicle.driver!.id, 12);
      expect(vehicle.driver!.name, 'Rafiqul Islam');
      expect(vehicle.driver!.phone, '+880 1712-345678');
      expect(vehicle.driver!.email, 'rafiq@starkgroup.com');
      expect(vehicle.driver!.licenseNumber, 'dl-10023');
      expect(vehicle.driver!.status, 'ACTIVE');
      expect(vehicle.driverName, 'Rafiqul Islam');
      expect(vehicle.toJson()['status'], 'ACTIVE');
      expect((vehicle.toJson()['driver'] as Map)['id'], 12);
    });

    test('parses vehicle JSON with null driver safely', () {
      final vehicle = Vehicle.fromJson(_vehicleJson(driver: null));

      expect(vehicle.driver, isNull);
      expect(vehicle.driverName, 'Rafiqul Islam');
      expect(vehicle.driverPhone, '+880 1712-345678');
      expect(vehicle.toJson().containsKey('driver'), isFalse);
    });
  });

  group('PageResponse<T>', () {
    test('parses generic page payloads', () {
      final page = PageResponse<Vehicle>.fromJson({
        'content': [_vehicleJson()],
        'page': 1,
        'size': 5,
        'totalElements': 6,
        'totalPages': 2,
        'first': false,
        'last': true,
        'hasNext': false,
        'hasPrevious': true,
      }, Vehicle.fromJson);

      expect(page.content, hasLength(1));
      expect(page.page, 1);
      expect(page.size, 5);
      expect(page.totalElements, 6);
      expect(page.totalPages, 2);
      expect(page.hasPrevious, isTrue);
      expect(page.hasNext, isFalse);
    });
  });

  group('ApiClient & VehicleRepository integration methods', () {
    test('executes PATCH request and parses updated Vehicle', () async {
      final adapter = _RecordingAdapter((options, _) async {
        return ResponseBody.fromString(
          jsonEncode({..._vehicleJson(), 'status': 'MAINTENANCE'}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final client = ApiClient(_buildTestDio(adapter));
      final repo = VehicleRepository(client);

      final updated = await repo.updateVehicleStatus(
        7,
        const UpdateVehicleStatusRequest(status: VehicleStatus.maintenance),
      );

      expect(adapter.lastOptions?.method, 'PATCH');
      expect(adapter.lastOptions?.path, '/api/vehicles/7/status');
      expect(jsonDecode(utf8.decode(adapter.lastBodyBytes!)), {
        'status': 'MAINTENANCE',
      });
      expect(updated.status, VehicleStatus.maintenance);
    });

    test('supports getVehicleById, assignDriver, and unassignDriver', () async {
      final adapter = _RecordingAdapter((options, _) async {
        final hasDriver = options.method != 'DELETE';
        return ResponseBody.fromString(
          jsonEncode(
            _vehicleJson(
              driver: hasDriver
                  ? {
                      'id': 3,
                      'name': 'Kamal Hasan',
                      'phone': '01700000000',
                      'email': null,
                      'licenseNumber': 'DL-3',
                      'status': 'ACTIVE',
                    }
                  : null,
            ),
          ),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repo = VehicleRepository(ApiClient(_buildTestDio(adapter)));

      final fetched = await repo.getVehicleById(7);
      expect(adapter.lastOptions?.method, 'GET');
      expect(adapter.lastOptions?.path, '/api/vehicles/7');
      expect(fetched.id, 7);

      final assigned = await repo.assignDriver(
        7,
        const AssignDriverRequest(driverId: 3),
      );
      expect(adapter.lastOptions?.method, 'PUT');
      expect(adapter.lastOptions?.path, '/api/vehicles/7/driver');
      expect(jsonDecode(utf8.decode(adapter.lastBodyBytes!)), {'driverId': 3});
      expect(assigned.driver?.id, 3);

      final unassigned = await repo.unassignDriver(7);
      expect(adapter.lastOptions?.method, 'DELETE');
      expect(adapter.lastOptions?.path, '/api/vehicles/7/driver');
      expect(unassigned.driver, isNull);
    });

    test(
      'postMultipart sets multipart boundary without mutating JSON default',
      () async {
        final adapter = _RecordingAdapter((options, _) async {
          return ResponseBody.fromString(
            jsonEncode({'id': 1, 'fileName': 'reg.pdf'}),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final dio = _buildTestDio(adapter);
        final client = ApiClient(dio);

        final formData = FormData.fromMap({
          'documentType': 'REGISTRATION',
          'file': MultipartFile.fromBytes([1, 2, 3, 4], filename: 'reg.pdf'),
        });

        final response = await client.postMultipart<Map<String, dynamic>>(
          AppConfig.vehicleDocumentsEndpoint(7),
          data: formData,
        );

        expect(adapter.lastOptions?.method, 'POST');
        expect(adapter.lastOptions?.path, '/api/vehicles/7/documents');
        final contentType =
            adapter.lastOptions?.headers[Headers.contentTypeHeader] as String?;
        expect(contentType, startsWith('multipart/form-data; boundary='));
        expect(dio.options.headers['Content-Type'], 'application/json');
        expect(response.data?['fileName'], 'reg.pdf');
      },
    );

    test(
      'getBytes configures ResponseType.bytes and returns raw bytes',
      () async {
        final pdfBytes = [0x25, 0x50, 0x44, 0x46];
        final adapter = _RecordingAdapter((options, _) async {
          return ResponseBody.fromBytes(
            pdfBytes,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
            },
          );
        });

        final client = ApiClient(_buildTestDio(adapter));
        final response = await client.getBytes(
          AppConfig.documentDownloadEndpoint(15),
        );

        expect(adapter.lastOptions?.method, 'GET');
        expect(adapter.lastOptions?.path, '/api/documents/15/download');
        expect(adapter.lastOptions?.responseType, ResponseType.bytes);
        expect(response.data, pdfBytes);
      },
    );

    test('maps Dio badResponse errors to ApiException consistently', () async {
      final adapter = _RecordingAdapter((options, _) async {
        return ResponseBody.fromString(
          jsonEncode({
            'status': 400,
            'error': 'Invalid Operation',
            'message': 'Cannot assign an inactive driver to a vehicle.',
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final client = ApiClient(_buildTestDio(adapter));

      expect(
        () => client.patch(
          AppConfig.vehicleStatusEndpoint(7),
          data: {'status': 'ACTIVE'},
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.message,
                'message',
                'Cannot assign an inactive driver to a vehicle.',
              ),
        ),
      );
    });
  });

  group('Shared UI widgets & VehicleStatusBadge', () {
    testWidgets('VehicleStatusBadge renders user-friendly labels', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithShadApp(
          const Column(
            children: [
              VehicleStatusBadge(status: VehicleStatus.active),
              VehicleStatusBadge(status: VehicleStatus.maintenance),
              VehicleStatusBadge(status: VehicleStatus.inactive),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Maintenance'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('ACTIVE'), findsNothing);
    });

    testWidgets('AppPaginationBar displays item label and triggers callbacks', (
      tester,
    ) async {
      int? lastPage;
      await tester.pumpWidget(
        _wrapWithShadApp(
          SizedBox(
            width: 900,
            child: AppPaginationBar(
              currentPage: 0,
              totalPages: 3,
              totalItems: 25,
              pageSize: 10,
              itemLabel: 'drivers',
              onPageChanged: (p) => lastPage = p,
              onPageSizeChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Showing 1-10 of 25 drivers'), findsOneWidget);
      expect(find.text('Page 1 of 3'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(lastPage, 1);
    });

    testWidgets('AppStateViews render loading, empty, no-results, and error', (
      tester,
    ) async {
      var retried = false;
      var resetCalled = false;
      var actionCalled = false;

      await tester.pumpWidget(
        _wrapWithShadApp(
          SingleChildScrollView(
            child: Column(
              children: [
                const AppLoadingState(message: 'Loading drivers...'),
                AppEmptyState(
                  icon: LucideIcons.users,
                  title: 'No drivers yet',
                  description: 'Add your first driver.',
                  actionLabel: 'Add Driver',
                  onAction: () => actionCalled = true,
                ),
                AppNoResultsState(onReset: () => resetCalled = true),
                AppErrorState(
                  message: 'Server unreachable',
                  onRetry: () => retried = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Loading drivers...'), findsOneWidget);
      expect(find.text('No drivers yet'), findsOneWidget);
      expect(find.text('No results found'), findsOneWidget);
      expect(find.text('Server unreachable'), findsOneWidget);

      await tester.ensureVisible(find.text('Add Driver'));
      await tester.tap(find.text('Add Driver'));
      await tester.ensureVisible(find.text('Reset Filters'));
      await tester.tap(find.text('Reset Filters'));
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(actionCalled, isTrue);
      expect(resetCalled, isTrue);
      expect(retried, isTrue);
    });
  });
}
