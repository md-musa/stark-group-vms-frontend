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
import 'package:frontend/features/documents/models/document_expiry_status.dart';
import 'package:frontend/features/documents/models/document_type.dart';
import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';
import 'package:frontend/features/documents/services/document_file_helper.dart';
import 'package:frontend/features/documents/widgets/document_expiry_badge.dart';
import 'package:frontend/features/documents/widgets/vehicle_documents_section.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_enums.dart';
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
  final Vehicle vehicle = Vehicle(
    id: 1,
    vehicleNumber: 'DM-GA-11-2041',
    vehicleType: VehicleType.car,
    brand: 'Toyota',
    model: 'Corolla',
    manufacturingYear: 2022,
    fuelType: FuelType.petrol,
    status: VehicleStatus.active,
  );

  @override
  Future<PageResponse<Vehicle>> getVehicles(VehicleQueryParams params) async {
    return PageResponse<Vehicle>(
      content: [vehicle],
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
  Future<Vehicle> getVehicleById(int id) async => vehicle;
}

class _MockDocumentRepository extends Fake implements DocumentRepository {
  List<VehicleDocument> seedDocuments = [];
  bool shouldFailList = false;
  Completer<List<VehicleDocument>>? pendingList;
  UploadDocumentRequest? lastUploadedRequest;
  int? lastUploadedVehicleId;
  int? lastDeletedDocumentId;
  int? lastDownloadedDocumentId;

  @override
  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) async {
    if (pendingList != null) return pendingList!.future;
    if (shouldFailList) {
      throw const ApiException(
        message: 'Unable to load vehicle documents.',
        statusCode: 500,
      );
    }
    return seedDocuments.where((d) => d.vehicleId == vehicleId).toList();
  }

  @override
  Future<VehicleDocument> getDocumentById(int documentId) async {
    return seedDocuments.firstWhere(
      (d) => d.id == documentId,
      orElse: () => throw const ApiException(
        message: 'Document not found',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<VehicleDocument> uploadDocument(
    int vehicleId,
    UploadDocumentRequest request,
  ) async {
    lastUploadedVehicleId = vehicleId;
    lastUploadedRequest = request;
    final created = VehicleDocument(
      id: 99,
      vehicleId: vehicleId,
      documentType: request.documentType,
      fileName: request.file.fileName,
      issueDate: request.issueDate,
      expiryDate: request.expiryDate,
      uploadedAt: DateTime(2026, 12, 3),
    );
    seedDocuments.insert(0, created);
    return created;
  }

  @override
  Future<Uint8List> downloadDocument(int documentId) async {
    lastDownloadedDocumentId = documentId;
    return Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);
  }

  @override
  Future<void> deleteDocument(int documentId) async {
    lastDeletedDocumentId = documentId;
    seedDocuments.removeWhere((d) => d.id == documentId);
  }
}

class _FakeDocumentFileHelper implements DocumentFileHelper {
  SelectedDocumentFile? nextPickedFile;
  String? lastSavedFileName;
  String? lastPreviewedFileName;

  @override
  Future<SelectedDocumentFile?> pickDocumentFile() async => nextPickedFile;

  @override
  Future<void> saveDownloadedBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {
    lastSavedFileName = fileName;
  }

  @override
  Future<void> openPreviewBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) async {
    lastPreviewedFileName = fileName;
  }
}

Map<String, dynamic> _docJson({
  int id = 10,
  int vehicleId = 1,
  String type = 'INSURANCE',
  String fileName = 'insurance.pdf',
  String? expiryDate = '2027-01-15',
}) {
  return {
    'id': id,
    'vehicleId': vehicleId,
    'documentType': type,
    'fileName': fileName,
    'issueDate': '2026-01-15',
    'expiryDate': expiryDate,
    'uploadedAt': '2026-12-01T09:00:00',
  };
}

void main() {
  group('Document models & expiry evaluation', () {
    test('DocumentType parses all backend enum values', () {
      expect(
        DocumentType.fromString('REGISTRATION'),
        DocumentType.registration,
      );
      expect(DocumentType.fromString('TAX_TOKEN'), DocumentType.taxToken);
      expect(DocumentType.fromString('INSURANCE'), DocumentType.insurance);
      expect(
        DocumentType.fromString('FITNESS_CERTIFICATE'),
        DocumentType.fitnessCertificate,
      );
      expect(DocumentType.fromString('OTHER'), DocumentType.other);
      expect(DocumentType.fromString(null), DocumentType.other);
    });

    test(
      'evaluateDocumentExpiry handles expired, 30-day window, valid, and null',
      () {
        final today = DateTime(2026, 12, 3);

        expect(
          evaluateDocumentExpiry(DateTime(2026, 12, 2), now: today),
          DocumentExpiryStatus.expired,
        );
        expect(
          evaluateDocumentExpiry(DateTime(2026, 12, 3), now: today),
          DocumentExpiryStatus.expiringSoon,
        );
        expect(
          evaluateDocumentExpiry(DateTime(2027, 1, 2), now: today),
          DocumentExpiryStatus.expiringSoon,
        );
        expect(
          evaluateDocumentExpiry(DateTime(2027, 1, 3), now: today),
          DocumentExpiryStatus.valid,
        );
        expect(
          evaluateDocumentExpiry(null, now: today),
          DocumentExpiryStatus.noExpiry,
        );
      },
    );

    test('SelectedDocumentFile validates file extension and size', () {
      final emptyFile = SelectedDocumentFile(
        fileName: 'doc.pdf',
        bytes: Uint8List(0),
      );
      expect(emptyFile.validate(), isNotNull);

      final badExt = SelectedDocumentFile(
        fileName: 'script.exe',
        bytes: Uint8List.fromList([1, 2, 3]),
      );
      expect(badExt.validate(), contains('Unsupported file type'));

      final tooBig = SelectedDocumentFile(
        fileName: 'huge.pdf',
        bytes: Uint8List(maxDocumentFileSizeBytes + 1),
      );
      expect(tooBig.validate(), contains('10 MB'));

      final valid = SelectedDocumentFile(
        fileName: 'fitness.webp',
        bytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(valid.validate(), isNull);
      expect(valid.resolvedContentType, 'image/webp');
    });
  });

  group('DocumentRepository', () {
    test(
      'list, getById, upload multipart, download bytes, and delete',
      () async {
        final adapter = _RecordingAdapter((options) async {
          if (options.method == 'GET' &&
              options.path == '/api/vehicles/1/documents') {
            return ResponseBody.fromString(
              jsonEncode([_docJson()]),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'GET' && options.path == '/api/documents/10') {
            return ResponseBody.fromString(
              jsonEncode(_docJson()),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'POST' &&
              options.path == '/api/vehicles/1/documents') {
            return ResponseBody.fromString(
              jsonEncode(_docJson(id: 11, type: 'TAX_TOKEN')),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          if (options.method == 'GET' &&
              options.path == '/api/documents/10/download') {
            return ResponseBody.fromBytes(
              [1, 2, 3, 4],
              200,
              headers: {
                Headers.contentTypeHeader: ['application/pdf'],
              },
            );
          }
          if (options.method == 'DELETE' &&
              options.path == '/api/documents/10') {
            return ResponseBody.fromString('', 204);
          }
          throw StateError(
            'Unexpected request: ${options.method} ${options.path}',
          );
        });

        final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
        dio.httpClientAdapter = adapter;
        final repo = DocumentRepository(ApiClient(dio));

        final docs = await repo.getVehicleDocuments(1);
        expect(docs, hasLength(1));
        expect(docs.first.documentType, DocumentType.insurance);

        final detail = await repo.getDocumentById(10);
        expect(detail.id, 10);

        final uploaded = await repo.uploadDocument(
          1,
          UploadDocumentRequest(
            documentType: DocumentType.taxToken,
            issueDate: DateTime(2026, 1, 1),
            expiryDate: DateTime(2027, 1, 1),
            file: SelectedDocumentFile(
              fileName: 'tax.pdf',
              bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
            ),
          ),
        );
        expect(uploaded.documentType, DocumentType.taxToken);
        expect(
          adapter.lastOptions?.headers[Headers.contentTypeHeader],
          startsWith('multipart/form-data; boundary='),
        );

        final bytes = await repo.downloadDocument(10);
        expect(bytes, [1, 2, 3, 4]);

        await repo.deleteDocument(10);
        expect(adapter.lastOptions?.method, 'DELETE');
        expect(adapter.lastOptions?.path, '/api/documents/10');
      },
    );
  });

  group('VehicleDocuments UI', () {
    testWidgets(
      'navigates from VehiclesScreen to VehicleDetailScreen and displays expiry statuses',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final mockDocs = _MockDocumentRepository()
          ..seedDocuments = [
            VehicleDocument(
              id: 1,
              vehicleId: 1,
              documentType: DocumentType.registration,
              fileName: 'reg.pdf',
              expiryDate: today.subtract(const Duration(days: 5)),
              uploadedAt: today,
            ),
            VehicleDocument(
              id: 2,
              vehicleId: 1,
              documentType: DocumentType.insurance,
              fileName: 'ins.pdf',
              expiryDate: today.add(const Duration(days: 10)),
              uploadedAt: today,
            ),
            VehicleDocument(
              id: 3,
              vehicleId: 1,
              documentType: DocumentType.fitnessCertificate,
              fileName: 'fitness.png',
              expiryDate: today.add(const Duration(days: 90)),
              uploadedAt: today,
            ),
          ];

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
              documentRepositoryProvider.overrideWithValue(mockDocs),
              documentFileHelperProvider.overrideWithValue(
                _FakeDocumentFileHelper(),
              ),
            ],
            child: const StarkGroupVmsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byIcon(LucideIcons.eye).first);
        await tester.tap(find.byIcon(LucideIcons.eye).first);
        await tester.pumpAndSettle();

        expect(find.text('Vehicle Documents'), findsOneWidget);
        expect(find.text('reg.pdf'), findsOneWidget);
        expect(find.text('ins.pdf'), findsOneWidget);
        expect(find.text('fitness.png'), findsOneWidget);
        expect(find.text('Expired'), findsOneWidget);
        expect(find.text('Expiring in 10 d'), findsOneWidget);
        expect(find.text('Valid'), findsOneWidget);
      },
    );

    testWidgets('handles loading, error + retry, and empty document states', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockDocs = _MockDocumentRepository()
        ..pendingList = Completer<List<VehicleDocument>>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            documentRepositoryProvider.overrideWithValue(mockDocs),
            documentFileHelperProvider.overrideWithValue(
              _FakeDocumentFileHelper(),
            ),
          ],
          child: ShadApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: VehicleDocumentsSection(
                  vehicleId: 1,
                  vehicleNumber: 'DM-GA-11-2041',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Loading vehicle documents...'), findsOneWidget);

      mockDocs.pendingList!.completeError(
        const ApiException(message: 'Unable to load vehicle documents.'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Failed to load documents'), findsOneWidget);

      mockDocs.pendingList = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No documents uploaded'), findsOneWidget);
    });

    testWidgets(
      'UploadDocumentDialog validates, picks file, and uploads document',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDocs = _MockDocumentRepository();
        final fileHelper = _FakeDocumentFileHelper()
          ..nextPickedFile = SelectedDocumentFile(
            fileName: 'tax-token-2026.pdf',
            bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
          );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              documentRepositoryProvider.overrideWithValue(mockDocs),
              documentFileHelperProvider.overrideWithValue(fileHelper),
            ],
            child: ShadApp(
              theme: AppTheme.light,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: VehicleDocumentsSection(
                    vehicleId: 1,
                    vehicleNumber: 'DM-GA-11-2041',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Upload Document').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Upload').last);
        await tester.pumpAndSettle();
        expect(find.text('Please select a document type'), findsOneWidget);
        expect(
          find.text('Please select a document file (PDF, JPG, PNG, or WEBP)'),
          findsOneWidget,
        );

        await tester.tap(find.text('Select document type'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tax Token').last);
        await tester.pumpAndSettle();

        final dateFields = find.byType(EditableText);
        await tester.enterText(dateFields.at(0), '2026-06-01');
        await tester.enterText(dateFields.at(1), '2026-05-01');

        await tester.tap(find.text('Choose File'));
        await tester.pumpAndSettle();
        expect(find.text('tax-token-2026.pdf'), findsOneWidget);

        await tester.tap(find.text('Upload').last);
        await tester.pumpAndSettle();
        expect(
          find.text('Expiry date must not be before issue date'),
          findsOneWidget,
        );

        await tester.enterText(dateFields.at(1), '2027-06-01');
        await tester.tap(find.text('Upload').last);
        await tester.pumpAndSettle();

        expect(mockDocs.lastUploadedVehicleId, 1);
        expect(
          mockDocs.lastUploadedRequest?.documentType,
          DocumentType.taxToken,
        );
        expect(find.text('tax-token-2026.pdf'), findsOneWidget);
      },
    );

    testWidgets(
      'supports preview, download, and delete confirmation for uploaded document',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockDocs = _MockDocumentRepository()
          ..seedDocuments = [
            VehicleDocument(
              id: 42,
              vehicleId: 1,
              documentType: DocumentType.insurance,
              fileName: 'policy.pdf',
              expiryDate: DateTime(2028, 1, 1),
              uploadedAt: DateTime(2026, 12, 1),
            ),
          ];
        final fileHelper = _FakeDocumentFileHelper();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              documentRepositoryProvider.overrideWithValue(mockDocs),
              documentFileHelperProvider.overrideWithValue(fileHelper),
            ],
            child: ShadApp(
              theme: AppTheme.light,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: VehicleDocumentsSection(
                    vehicleId: 1,
                    vehicleNumber: 'DM-GA-11-2041',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Preview dialog
        await tester.tap(find.byIcon(LucideIcons.eye).first);
        await tester.pumpAndSettle();
        expect(find.text('Document Details'), findsOneWidget);
        expect(find.text('Open PDF'), findsOneWidget);

        await tester.tap(find.text('Open PDF'));
        await tester.pumpAndSettle();
        expect(fileHelper.lastPreviewedFileName, 'policy.pdf');

        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Direct download button
        await tester.tap(find.byIcon(LucideIcons.download).first);
        await tester.pumpAndSettle();
        expect(mockDocs.lastDownloadedDocumentId, 42);
        expect(fileHelper.lastSavedFileName, 'policy.pdf');

        // Delete confirmation dialog
        await tester.tap(find.byIcon(LucideIcons.trash2).first);
        await tester.pumpAndSettle();
        expect(find.text('Delete Document'), findsOneWidget);

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(mockDocs.lastDeletedDocumentId, 42);
        expect(find.text('No documents uploaded'), findsOneWidget);
      },
    );

    testWidgets('DocumentExpiryBadge renders expected labels', (tester) async {
      await tester.pumpWidget(
        ShadApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Column(
              children: [
                DocumentExpiryBadge(status: DocumentExpiryStatus.expired),
                DocumentExpiryBadge(
                  status: DocumentExpiryStatus.expiringSoon,
                  daysRemaining: 0,
                ),
                DocumentExpiryBadge(
                  status: DocumentExpiryStatus.expiringSoon,
                  daysRemaining: 12,
                ),
                DocumentExpiryBadge(status: DocumentExpiryStatus.valid),
                DocumentExpiryBadge(status: DocumentExpiryStatus.noExpiry),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Expired'), findsOneWidget);
      expect(find.text('Expires today'), findsOneWidget);
      expect(find.text('Expiring in 12 d'), findsOneWidget);
      expect(find.text('Valid'), findsOneWidget);
      expect(find.text('No Expiry'), findsOneWidget);
    });
  });
}
