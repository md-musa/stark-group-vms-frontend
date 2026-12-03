import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/dashboard/models/dashboard_summary.dart';
import 'package:frontend/features/dashboard/models/document_expiry_summary.dart';
import 'package:frontend/features/dashboard/models/maintenance_summary.dart';

class DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepository(this._apiClient);

  Future<T> _fetchObject<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final response = await _apiClient.get(path);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return fromJson(data);
      }
      throw const ApiException(
        message: 'Invalid response format received from server.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'An unexpected error occurred: ${e.toString()}',
      );
    }
  }

  Future<DashboardSummary> getSummary() {
    return _fetchObject(
      AppConfig.dashboardSummaryEndpoint,
      DashboardSummary.fromJson,
    );
  }

  Future<DocumentExpirySummary> getDocumentExpirySummary() {
    return _fetchObject(
      AppConfig.dashboardDocumentExpiryEndpoint,
      DocumentExpirySummary.fromJson,
    );
  }

  Future<MaintenanceSummary> getMaintenanceSummary() {
    return _fetchObject(
      AppConfig.dashboardMaintenanceEndpoint,
      MaintenanceSummary.fromJson,
    );
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DashboardRepository(apiClient);
});
