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
import 'package:frontend/features/maintenance/models/maintenance_query_params.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/models/maintenance_request.dart';
import 'package:frontend/features/maintenance/providers/maintenance_providers.dart';
import 'package:frontend/features/maintenance/repositories/maintenance_repository.dart';
import 'package:frontend/features/maintenance/widgets/maintenance_detail_dialog.dart';
import 'package:frontend/features/maintenance/widgets/vehicle_maintenance_section.dart';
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

class _MockMaintenanceRepository extends Fake implements MaintenanceRepository {
  List<MaintenanceRecord> seedRecords = [];
  Completer<PageResponse<MaintenanceRecord>>? pendingList;
  Completer<MaintenanceRecord>? pendingDetail;
  bool shouldFailList = false;
  bool shouldFailDetail = false;
  bool shouldFailDelete = false;
  ApiException? submitException;

  int listCalls = 0;
  MaintenanceQueryParams? lastListParams;
  int? lastListVehicleId;
  int? lastDetailRecordId;
  int? lastCreatedVehicleId;
  CreateMaintenanceRecordRequest? lastCreatedRequest;
  int? lastUpdatedRecordId;
  UpdateMaintenanceRecordRequest? lastUpdatedRequest;
  int? lastDeletedRecordId;

  @override
  Future<PageResponse<MaintenanceRecord>> getVehicleMaintenanceHistory(
    int vehicleId,
    MaintenanceQueryParams params,
  ) async {
    listCalls++;
    lastListVehicleId = vehicleId;
    lastListParams = params;
    if (pendingList != null) return pendingList!.future;
    if (shouldFailList) {
      throw const ApiException(
        message: 'Unable to load maintenance history.',
        statusCode: 500,
      );
    }

    final filtered = seedRecords
        .where((r) => r.vehicleId == vehicleId)
        .toList();
    final total = filtered.length;
    final totalPages = total == 0 ? 0 : (total / params.size).ceil();
    final start = (params.page * params.size).clamp(0, total);
    final end = (start + params.size).clamp(0, total);
    final content = filtered.sublist(start, end);

    return PageResponse<MaintenanceRecord>(
      content: content,
      page: params.page,
      size: params.size,
      totalElements: total,
      totalPages: totalPages,
      first: params.page == 0,
      last: totalPages == 0 || params.page >= totalPages - 1,
      hasNext: params.page < totalPages - 1,
      hasPrevious: params.page > 0,
    );
  }

  @override
  Future<MaintenanceRecord> getMaintenanceRecordById(int recordId) async {
    lastDetailRecordId = recordId;
    if (pendingDetail != null) return pendingDetail!.future;
    if (shouldFailDetail) {
      throw const ApiException(
        message: 'Maintenance record not found.',
        statusCode: 404,
      );
    }
    return seedRecords.firstWhere(
      (r) => r.id == recordId,
      orElse: () => throw const ApiException(
        message: 'Maintenance record not found.',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<MaintenanceRecord> createMaintenanceRecord(
    int vehicleId,
    CreateMaintenanceRecordRequest request,
  ) async {
    lastCreatedVehicleId = vehicleId;
    lastCreatedRequest = request;
    if (submitException != null) throw submitException!;
    final created = MaintenanceRecord(
      id: 100 + seedRecords.length,
      vehicleId: vehicleId,
      vehicleNumber: 'DM-GA-11-2041',
      maintenanceType: request.maintenanceType,
      maintenanceDate: request.maintenanceDate,
      cost: request.cost,
      workshop: request.workshop?.trim().isEmpty == true
          ? null
          : request.workshop?.trim(),
      vendor: request.vendor?.trim().isEmpty == true
          ? null
          : request.vendor?.trim(),
      notes: request.notes?.trim().isEmpty == true
          ? null
          : request.notes?.trim(),
      createdAt: DateTime(2026, 12, 4, 10, 0),
    );
    seedRecords.insert(0, created);
    return created;
  }

  @override
  Future<MaintenanceRecord> updateMaintenanceRecord(
    int recordId,
    UpdateMaintenanceRecordRequest request,
  ) async {
    lastUpdatedRecordId = recordId;
    lastUpdatedRequest = request;
    if (submitException != null) throw submitException!;
    final index = seedRecords.indexWhere((r) => r.id == recordId);
    final updated = MaintenanceRecord(
      id: recordId,
      vehicleId: index >= 0 ? seedRecords[index].vehicleId : 1,
      vehicleNumber: 'DM-GA-11-2041',
      maintenanceType: request.maintenanceType,
      maintenanceDate: request.maintenanceDate,
      cost: request.cost,
      workshop: request.workshop?.trim().isEmpty == true
          ? null
          : request.workshop?.trim(),
      vendor: request.vendor?.trim().isEmpty == true
          ? null
          : request.vendor?.trim(),
      notes: request.notes?.trim().isEmpty == true
          ? null
          : request.notes?.trim(),
      createdAt: index >= 0 ? seedRecords[index].createdAt : DateTime.now(),
    );
    if (index >= 0) {
      seedRecords[index] = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteMaintenanceRecord(int recordId) async {
    lastDeletedRecordId = recordId;
    if (shouldFailDelete) {
      throw const ApiException(
        message: 'Unable to delete maintenance record.',
        statusCode: 500,
      );
    }
    seedRecords.removeWhere((r) => r.id == recordId);
  }
}

Map<String, dynamic> _maintenanceJson({
  int id = 10,
  int vehicleId = 1,
  String vehicleNumber = 'DM-GA-11-2041',
  String maintenanceType = 'Oil Change',
  String maintenanceDate = '2026-03-15',
  num cost = 4500.50,
  String? workshop = 'Stark Auto Workshop',
  String? vendor = 'Navana Parts',
  String? notes = 'Changed engine oil and filter',
}) {
  return {
    'id': id,
    'vehicleId': vehicleId,
    'vehicleNumber': vehicleNumber,
    'maintenanceType': maintenanceType,
    'maintenanceDate': maintenanceDate,
    'cost': cost,
    'workshop': workshop,
    'vendor': vendor,
    'notes': notes,
    'createdAt': '2026-03-15T10:30:00',
  };
}

Widget _wrapSection({
  required _MockMaintenanceRepository repository,
  ProviderContainer? container,
}) {
  final app = ShadApp(
    theme: AppTheme.light,
    home: const Scaffold(
      body: SingleChildScrollView(
        child: VehicleMaintenanceSection(
          vehicleId: 1,
          vehicleNumber: 'DM-GA-11-2041',
        ),
      ),
    ),
  );

  if (container != null) {
    return UncontrolledProviderScope(container: container, child: app);
  }

  return ProviderScope(
    overrides: [maintenanceRepositoryProvider.overrideWithValue(repository)],
    child: app,
  );
}

void main() {
  group('Maintenance models & formatting', () {
    test('MaintenanceRecord parses JSON and formats cost as currency', () {
      final record = MaintenanceRecord.fromJson(_maintenanceJson());

      expect(record.id, 10);
      expect(record.vehicleId, 1);
      expect(record.vehicleNumber, 'DM-GA-11-2041');
      expect(record.maintenanceType, 'Oil Change');
      expect(record.maintenanceDate, DateTime(2026, 3, 15));
      expect(record.cost, 4500.50);
      expect(record.formattedCost, 'BDT 4,500.50');
      expect(record.workshop, 'Stark Auto Workshop');
      expect(record.vendor, 'Navana Parts');
      expect(record.notes, 'Changed engine oil and filter');
      expect(record.createdAt, DateTime(2026, 3, 15, 10, 30));

      expect(formatMaintenanceCost(0), 'BDT 0.00');
      expect(formatMaintenanceCost(1250000.75), 'BDT 1,250,000.75');

      final json = record.toJson();
      expect(json['maintenanceDate'], '2026-03-15');
      expect(json['cost'], 4500.50);
    });

    test('MaintenanceRecord handles nullable optional fields safely', () {
      final record = MaintenanceRecord.fromJson(
        _maintenanceJson(workshop: null, vendor: null, notes: null, cost: 0),
      );

      expect(record.workshop, isNull);
      expect(record.vendor, isNull);
      expect(record.notes, isNull);
      expect(record.formattedCost, 'BDT 0.00');
    });

    test('Create and Update requests normalize optional blanks to null and format date', () {
      final createReq = CreateMaintenanceRecordRequest(
        maintenanceType: '  Brake Service  ',
        maintenanceDate: DateTime(2026, 5, 2),
        cost: 3200.456,
        workshop: '   ',
        vendor: '  Brembo BD ',
        notes: '',
      );

      expect(createReq.toJson(), {
        'maintenanceType': 'Brake Service',
        'maintenanceDate': '2026-05-02',
        'cost': 3200.46,
        'workshop': null,
        'vendor': 'Brembo BD',
        'notes': null,
      });

      final updateReq = UpdateMaintenanceRecordRequest(
        maintenanceType: 'Engine Tune-up',
        maintenanceDate: DateTime(2026, 6, 10),
        cost: 6200,
        workshop: 'City Garage',
        vendor: null,
        notes: 'Full inspection',
      );

      expect(updateReq.toJson(), {
        'maintenanceType': 'Engine Tune-up',
        'maintenanceDate': '2026-06-10',
        'cost': 6200.0,
        'workshop': 'City Garage',
        'vendor': null,
        'notes': 'Full inspection',
      });
    });

    test(
      'MaintenanceQueryParams and MaintenanceSortPreset work consistently',
      () {
        const defaults = MaintenanceQueryParams();
        expect(defaults.toQueryParameters(), {
          'page': 0,
          'size': 10,
          'sortBy': 'maintenanceDate',
          'direction': 'DESC',
        });

        final updated = defaults.copyWith(
          page: 2,
          size: 5,
          sortBy: 'cost',
          direction: 'ASC',
        );
        expect(updated.toQueryParameters(), {
          'page': 2,
          'size': 5,
          'sortBy': 'cost',
          'direction': 'ASC',
        });
        expect(updated == defaults, isFalse);

        expect(
          MaintenanceSortPreset.fromSort('maintenanceDate', 'desc'),
          MaintenanceSortPreset.newestFirst,
        );
        expect(
          MaintenanceSortPreset.fromSort('cost', 'DESC'),
          MaintenanceSortPreset.highestCost,
        );
        expect(MaintenanceSortPreset.fromSort('workshop', 'ASC'), isNull);
      },
    );
  });

  group('MaintenanceRepository', () {
    test(
      'executes list, getById, create, update, and delete endpoints',
      () async {
        final adapter = _RecordingAdapter((options) async {
          if (options.method == 'GET' &&
              options.path == '/api/vehicles/1/maintenance') {
            return ResponseBody.fromString(
              jsonEncode({
                'content': [_maintenanceJson()],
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
          if (options.method == 'GET' &&
              options.path == '/api/maintenance/10') {
            return ResponseBody.fromString(
              jsonEncode(_maintenanceJson()),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'POST' &&
              options.path == '/api/vehicles/1/maintenance') {
            return ResponseBody.fromString(
              jsonEncode(
                _maintenanceJson(id: 11, maintenanceType: 'Tire Replacement'),
              ),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'PUT' &&
              options.path == '/api/maintenance/11') {
            return ResponseBody.fromString(
              jsonEncode(
                _maintenanceJson(
                  id: 11,
                  maintenanceType: 'Wheel Alignment',
                  cost: 2800,
                ),
              ),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'DELETE' &&
              options.path == '/api/maintenance/11') {
            return ResponseBody.fromString('', 204);
          }
          throw StateError(
            'Unexpected request: ${options.method} ${options.path}',
          );
        });

        final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
        dio.httpClientAdapter = adapter;
        final repo = MaintenanceRepository(ApiClient(dio));

        final history = await repo.getVehicleMaintenanceHistory(
          1,
          const MaintenanceQueryParams(
            page: 0,
            size: 10,
            sortBy: 'cost',
            direction: 'DESC',
          ),
        );
        expect(adapter.lastOptions?.queryParameters, {
          'page': 0,
          'size': 10,
          'sortBy': 'cost',
          'direction': 'DESC',
        });
        expect(history.content, hasLength(1));
        expect(history.content.first.maintenanceType, 'Oil Change');

        final detail = await repo.getMaintenanceRecordById(10);
        expect(detail.id, 10);

        final created = await repo.createMaintenanceRecord(
          1,
          CreateMaintenanceRecordRequest(
            maintenanceType: 'Tire Replacement',
            maintenanceDate: DateTime(2026, 3, 15),
            cost: 4500.50,
            workshop: 'Stark Auto Workshop',
            vendor: 'Navana Parts',
            notes: 'Changed tires',
          ),
        );
        expect(created.id, 11);
        expect(created.maintenanceType, 'Tire Replacement');
        expect(jsonDecode(utf8.decode(adapter.lastBodyBytes!)), {
          'maintenanceType': 'Tire Replacement',
          'maintenanceDate': '2026-03-15',
          'cost': 4500.5,
          'workshop': 'Stark Auto Workshop',
          'vendor': 'Navana Parts',
          'notes': 'Changed tires',
        });

        final updated = await repo.updateMaintenanceRecord(
          11,
          UpdateMaintenanceRecordRequest(
            maintenanceType: 'Wheel Alignment',
            maintenanceDate: DateTime(2026, 3, 20),
            cost: 2800,
          ),
        );
        expect(updated.maintenanceType, 'Wheel Alignment');
        expect(updated.cost, 2800.0);

        await repo.deleteMaintenanceRecord(11);
        expect(adapter.lastOptions?.method, 'DELETE');
        expect(adapter.lastOptions?.path, '/api/maintenance/11');
      },
    );

    test('maps API validation error responses to ApiException', () async {
      final adapter = _RecordingAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'status': 400,
            'error': 'Validation Failed',
            'message': 'Validation failed for one or more fields.',
            'fieldErrors': {'cost': 'Cost must not be negative'},
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
      dio.httpClientAdapter = adapter;
      final repo = MaintenanceRepository(ApiClient(dio));

      expect(
        () => repo.createMaintenanceRecord(
          1,
          CreateMaintenanceRecordRequest(
            maintenanceType: 'Oil Change',
            maintenanceDate: DateTime(2026, 3, 15),
            cost: -10,
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.fieldErrors?['cost'],
                'fieldErrors[cost]',
                'Cost must not be negative',
              ),
        ),
      );
    });
  });

  group('VehicleMaintenanceSection UI, forms & states', () {
    testWidgets('handles loading, error + retry, empty, and refresh states', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = _MockMaintenanceRepository()
        ..pendingList = Completer<PageResponse<MaintenanceRecord>>();

      await tester.pumpWidget(_wrapSection(repository: mockRepo));
      await tester.pump();

      expect(find.text('Loading maintenance history...'), findsOneWidget);

      mockRepo.pendingList!.completeError(
        const ApiException(message: 'Unable to load maintenance history.'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Failed to load maintenance history'), findsOneWidget);
      expect(find.text('Unable to load maintenance history.'), findsOneWidget);

      mockRepo.pendingList = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('No maintenance records yet'), findsOneWidget);

      final callsBeforeRefresh = mockRepo.listCalls;
      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();

      expect(mockRepo.listCalls, greaterThan(callsBeforeRefresh));
    });

    testWidgets(
      'displays formatted currency costs, pagination, and sorting controls',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockRepo = _MockMaintenanceRepository()
          ..seedRecords = [
            for (int i = 1; i <= 12; i++)
              MaintenanceRecord(
                id: i,
                vehicleId: 1,
                vehicleNumber: 'DM-GA-11-2041',
                maintenanceType: 'Service $i',
                maintenanceDate: DateTime(2026, 12, i),
                cost: 1000.0 * i + 0.5,
                workshop: 'Workshop $i',
                vendor: 'Vendor $i',
                notes: 'Notes for service $i',
              ),
          ];

        await tester.pumpWidget(_wrapSection(repository: mockRepo));
        await tester.pumpAndSettle();

        expect(find.text('12 Total Records'), findsOneWidget);
        expect(find.text('BDT 1,000.50'), findsOneWidget);
        expect(find.text('Showing 1-10 of 12 records'), findsOneWidget);
        expect(find.text('Page 1 of 2'), findsOneWidget);

        // Next page
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(mockRepo.lastListParams?.page, 1);
        expect(find.text('Showing 11-12 of 12 records'), findsOneWidget);
        expect(find.text('Service 11'), findsOneWidget);

        // Preset sort resets to page 0 and sends sortBy/direction
        await tester.tap(find.text('Date: Newest First'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cost: Highest First').last);
        await tester.pumpAndSettle();

        expect(mockRepo.lastListParams?.page, 0);
        expect(mockRepo.lastListParams?.sortBy, 'cost');
        expect(mockRepo.lastListParams?.direction, 'DESC');

        // Column header sort toggles direction
        await tester.tap(find.text('Cost'));
        await tester.pumpAndSettle();
        expect(mockRepo.lastListParams?.sortBy, 'cost');
        expect(mockRepo.lastListParams?.direction, 'ASC');
      },
    );

    testWidgets(
      'Add Maintenance dialog validates required and numeric/date fields and creates record',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockRepo = _MockMaintenanceRepository();

        await tester.pumpWidget(_wrapSection(repository: mockRepo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Maintenance').first);
        await tester.pumpAndSettle();

        // Empty submission triggers validation errors
        await tester.tap(find.text('Save Maintenance'));
        await tester.pumpAndSettle();
        expect(find.text('Maintenance type is required'), findsOneWidget);
        expect(find.text('Maintenance date is required'), findsOneWidget);
        expect(find.text('Cost is required'), findsOneWidget);
        expect(mockRepo.lastCreatedRequest, isNull);

        // Invalid date & negative / excessive decimal cost
        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Oil Change');
        await tester.enterText(fields.at(1), '2026-02-31');
        await tester.enterText(fields.at(2), '-50');

        await tester.tap(find.text('Save Maintenance'));
        await tester.pumpAndSettle();
        expect(find.text('Use YYYY-MM-DD format'), findsOneWidget);
        expect(find.text('Cost must not be negative'), findsOneWidget);

        await tester.enterText(fields.at(2), '120.555');
        await tester.tap(find.text('Save Maintenance'));
        await tester.pumpAndSettle();
        expect(
          find.text('Cost allows up to 10 digits and 2 decimal places'),
          findsOneWidget,
        );

        // Valid input submits successfully
        await tester.enterText(fields.at(1), '2026-12-03');
        await tester.enterText(fields.at(2), '4500.50');
        await tester.enterText(fields.at(3), 'Stark Auto Workshop');
        await tester.enterText(fields.at(4), 'Navana Parts');
        await tester.enterText(fields.at(5), 'Synthetic oil replacement');

        await tester.tap(find.text('Save Maintenance'));
        await tester.pumpAndSettle();

        expect(mockRepo.lastCreatedVehicleId, 1);
        expect(mockRepo.lastCreatedRequest?.maintenanceType, 'Oil Change');
        expect(
          mockRepo.lastCreatedRequest?.maintenanceDate,
          DateTime(2026, 12, 3),
        );
        expect(mockRepo.lastCreatedRequest?.cost, 4500.50);
        expect(mockRepo.lastCreatedRequest?.workshop, 'Stark Auto Workshop');
        expect(mockRepo.lastCreatedRequest?.vendor, 'Navana Parts');
        expect(mockRepo.lastCreatedRequest?.notes, 'Synthetic oil replacement');
        expect(find.text('BDT 4,500.50'), findsWidgets);
      },
    );

    testWidgets(
      'supports record details dialog, edit form update, and delete confirmation with page adjustment',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockRepo = _MockMaintenanceRepository()
          ..seedRecords = [
            for (int i = 1; i <= 11; i++)
              MaintenanceRecord(
                id: i,
                vehicleId: 1,
                vehicleNumber: 'DM-GA-11-2041',
                maintenanceType: i == 11 ? 'Brake Overhaul' : 'Service $i',
                maintenanceDate: DateTime(2026, 12, i),
                cost: 2500.0 + i,
                workshop: 'Central Garage',
                vendor: 'Genuine Parts',
                notes: i == 11 ? 'Replaced brake pads and rotors' : null,
                createdAt: DateTime(2026, 12, i, 9, 0),
              ),
          ];

        final container = ProviderContainer(
          overrides: [
            maintenanceRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        container.read(maintenanceQueryParamsProvider(1).notifier).state =
            const MaintenanceQueryParams(page: 1);

        await tester.pumpWidget(
          _wrapSection(repository: mockRepo, container: container),
        );
        await tester.pumpAndSettle();

        // Page 2 has only item #11 ('Brake Overhaul')
        expect(find.text('Brake Overhaul'), findsOneWidget);

        // Open details dialog via eye button
        await tester.tap(find.byIcon(LucideIcons.eye).first);
        await tester.pumpAndSettle();
        expect(mockRepo.lastDetailRecordId, 11);
        expect(find.text('Maintenance Record Details'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(MaintenanceDetailDialog),
            matching: find.text('Replaced brake pads and rotors'),
          ),
          findsOneWidget,
        );
        expect(find.text('BDT 2,511.00'), findsWidgets);

        // Edit directly from details dialog
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Maintenance (DM-GA-11-2041)'), findsOneWidget);

        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Brake Pad & Rotor Service');
        await tester.enterText(fields.at(2), '3100.75');

        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(mockRepo.lastUpdatedRecordId, 11);
        expect(
          mockRepo.lastUpdatedRequest?.maintenanceType,
          'Brake Pad & Rotor Service',
        );
        expect(mockRepo.lastUpdatedRequest?.cost, 3100.75);
        expect(find.text('Brake Pad & Rotor Service'), findsOneWidget);
        expect(find.text('BDT 3,100.75'), findsWidgets);

        // Delete confirmation: cancel first
        await tester.tap(find.byIcon(LucideIcons.trash2).first);
        await tester.pumpAndSettle();
        expect(find.text('Delete Maintenance Record'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(mockRepo.lastDeletedRecordId, isNull);

        // Confirm delete of last item on page 1 -> resets page to 0
        await tester.tap(find.byIcon(LucideIcons.trash2).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(mockRepo.lastDeletedRecordId, 11);
        expect(container.read(maintenanceQueryParamsProvider(1)).page, 0);
        expect(find.text('Showing 1-10 of 10 records'), findsOneWidget);
      },
    );

    testWidgets(
      'displays server-side fieldErrors on MaintenanceForm submission failure',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockRepo = _MockMaintenanceRepository()
          ..submitException = const ApiException(
            message: 'Validation failed',
            statusCode: 400,
            fieldErrors: {
              'maintenanceType': 'Maintenance type is invalid on server',
            },
          );

        await tester.pumpWidget(_wrapSection(repository: mockRepo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Maintenance').first);
        await tester.pumpAndSettle();

        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Oil Change');
        await tester.enterText(fields.at(1), '2026-12-03');
        await tester.enterText(fields.at(2), '1200');

        await tester.tap(find.text('Save Maintenance'));
        await tester.pumpAndSettle();

        expect(find.text('Validation failed'), findsOneWidget);
        expect(
          find.text('Maintenance type is invalid on server'),
          findsOneWidget,
        );
      },
    );
  });
}
