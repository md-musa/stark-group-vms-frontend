import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';
import 'package:frontend/features/documents/repositories/document_repository.dart';

final vehicleDocumentsProvider = FutureProvider.autoDispose
    .family<List<VehicleDocument>, int>((ref, vehicleId) {
      final repository = ref.watch(documentRepositoryProvider);
      return repository.getVehicleDocuments(vehicleId);
    });

final documentDetailProvider = FutureProvider.autoDispose
    .family<VehicleDocument, int>((ref, documentId) {
      final repository = ref.watch(documentRepositoryProvider);
      return repository.getDocumentById(documentId);
    });
