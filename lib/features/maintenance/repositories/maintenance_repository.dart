import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/maintenance/models/maintenance_query_params.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/models/maintenance_request.dart';
import 'package:frontend/shared/models/page_response.dart';

class MaintenanceRepository {
  final ApiClient _apiClient;

  MaintenanceRepository(this._apiClient);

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

  MaintenanceRecord _parseRecord(dynamic data) {
    if (data is Map<String, dynamic>) {
      return MaintenanceRecord.fromJson(data);
    }
    throw const ApiException(
      message: 'Invalid response format received from server.',
    );
  }

  Future<PageResponse<MaintenanceRecord>> getVehicleMaintenanceHistory(
    int vehicleId,
    MaintenanceQueryParams params,
  ) {
    return _guard(() async {
      final response = await _apiClient.get(
        AppConfig.vehicleMaintenanceEndpoint(vehicleId),
        queryParameters: params.toQueryParameters(),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return PageResponse<MaintenanceRecord>.fromJson(
          data,
          MaintenanceRecord.fromJson,
        );
      }
      throw const ApiException(
        message: 'Invalid response format received from server.',
      );
    });
  }

  Future<MaintenanceRecord> getMaintenanceRecordById(int recordId) {
    return _guard(() async {
      final response = await _apiClient.get(
        AppConfig.maintenanceByIdEndpoint(recordId),
      );
      return _parseRecord(response.data);
    });
  }

  Future<MaintenanceRecord> createMaintenanceRecord(
    int vehicleId,
    CreateMaintenanceRecordRequest request,
  ) {
    return _guard(() async {
      final response = await _apiClient.post(
        AppConfig.vehicleMaintenanceEndpoint(vehicleId),
        data: request.toJson(),
      );
      return _parseRecord(response.data);
    });
  }

  Future<MaintenanceRecord> updateMaintenanceRecord(
    int recordId,
    UpdateMaintenanceRecordRequest request,
  ) {
    return _guard(() async {
      final response = await _apiClient.put(
        AppConfig.maintenanceByIdEndpoint(recordId),
        data: request.toJson(),
      );
      return _parseRecord(response.data);
    });
  }

  Future<void> deleteMaintenanceRecord(int recordId) {
    return _guard(() async {
      await _apiClient.delete(AppConfig.maintenanceByIdEndpoint(recordId));
    });
  }
}

final maintenanceRepositoryProvider = Provider<MaintenanceRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MaintenanceRepository(apiClient);
});
