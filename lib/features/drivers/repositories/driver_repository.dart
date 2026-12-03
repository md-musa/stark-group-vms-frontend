import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/drivers/models/create_driver_request.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/models/driver_query_params.dart';
import 'package:frontend/features/drivers/models/update_driver_request.dart';
import 'package:frontend/shared/models/page_response.dart';

class DriverRepository {
  final ApiClient _apiClient;

  DriverRepository(this._apiClient);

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

  Driver _parseDriver(dynamic data) {
    if (data is Map<String, dynamic>) {
      return Driver.fromJson(data);
    }
    throw const ApiException(
      message: 'Invalid response format received from server.',
    );
  }

  Future<PageResponse<Driver>> getDrivers(DriverQueryParams params) {
    return _guard(() async {
      final response = await _apiClient.get(
        AppConfig.driversEndpoint,
        queryParameters: params.toQueryParameters(),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return PageResponse<Driver>.fromJson(data, Driver.fromJson);
      }
      throw const ApiException(
        message: 'Invalid response format received from server.',
      );
    });
  }

  Future<Driver> getDriverById(int id) {
    return _guard(() async {
      final response = await _apiClient.get(AppConfig.driverByIdEndpoint(id));
      return _parseDriver(response.data);
    });
  }

  Future<Driver> createDriver(CreateDriverRequest request) {
    return _guard(() async {
      final response = await _apiClient.post(
        AppConfig.driversEndpoint,
        data: request.toJson(),
      );
      return _parseDriver(response.data);
    });
  }

  Future<Driver> updateDriver(int id, UpdateDriverRequest request) {
    return _guard(() async {
      final response = await _apiClient.put(
        AppConfig.driverByIdEndpoint(id),
        data: request.toJson(),
      );
      return _parseDriver(response.data);
    });
  }

  Future<void> deleteDriver(int id) {
    return _guard(() async {
      await _apiClient.delete(AppConfig.driverByIdEndpoint(id));
    });
  }
}

final driverRepositoryProvider = Provider<DriverRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DriverRepository(apiClient);
});
