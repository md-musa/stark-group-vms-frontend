import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/documents/models/upload_document_request.dart';
import 'package:frontend/features/documents/models/vehicle_document.dart';

class DocumentRepository {
  final ApiClient _apiClient;

  DocumentRepository(this._apiClient);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'An unexpected error occurred: ${e.toString()}',
      );
    }
  }

  VehicleDocument _parseDocument(dynamic data) {
    if (data is Map<String, dynamic>) {
      return VehicleDocument.fromJson(data);
    }
    throw const ApiException(
      message: 'Invalid response format received from server.',
    );
  }

  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) {
    return _guard(() async {
      final response = await _apiClient.get(
        AppConfig.vehicleDocumentsEndpoint(vehicleId),
      );
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(VehicleDocument.fromJson)
            .toList();
      }
      throw const ApiException(
        message: 'Invalid response format received from server.',
      );
    });
  }

  Future<VehicleDocument> getDocumentById(int documentId) {
    return _guard(() async {
      final response = await _apiClient.get(
        AppConfig.documentByIdEndpoint(documentId),
      );
      return _parseDocument(response.data);
    });
  }

  Future<VehicleDocument> uploadDocument(
    int vehicleId,
    UploadDocumentRequest request,
  ) {
    return _guard(() async {
      final response = await _apiClient.postMultipart(
        AppConfig.vehicleDocumentsEndpoint(vehicleId),
        data: request.toFormData(),
      );
      return _parseDocument(response.data);
    });
  }

  Future<Uint8List> downloadDocument(int documentId) {
    return _guard(() async {
      final response = await _apiClient.getBytes(
        AppConfig.documentDownloadEndpoint(documentId),
      );
      final data = response.data;
      if (data != null) {
        return Uint8List.fromList(data);
      }
      throw const ApiException(
        message: 'Empty file response received from server.',
      );
    });
  }

  Future<void> deleteDocument(int documentId) {
    return _guard(() async {
      await _apiClient.delete(AppConfig.documentByIdEndpoint(documentId));
    });
  }
}

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DocumentRepository(apiClient);
});
