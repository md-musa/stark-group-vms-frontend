import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/features/vehicles/models/assign_driver_request.dart';
import 'package:frontend/features/vehicles/models/create_vehicle_request.dart';
import 'package:frontend/features/vehicles/models/update_vehicle_request.dart';
import 'package:frontend/features/vehicles/models/update_vehicle_status_request.dart';
import 'package:frontend/features/vehicles/models/vehicle.dart';
import 'package:frontend/features/vehicles/models/vehicle_query_params.dart';
import 'package:frontend/shared/models/page_response.dart';

class VehicleRepository {
  final ApiClient _apiClient;

  VehicleRepository(this._apiClient);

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

  Vehicle _parseVehicle(dynamic data) {
    if (data is Map<String, dynamic>) {
      return Vehicle.fromJson(data);
    }
    throw const ApiException(
      message: 'Invalid response format received from server.',
    );
  }

  Future<PageResponse<Vehicle>> getVehicles(VehicleQueryParams params) {
    return _guard(() async {
      final response = await _apiClient.get(
        AppConfig.vehiclesEndpoint,
        queryParameters: params.toQueryParameters(),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return PageResponse<Vehicle>.fromJson(data, Vehicle.fromJson);
      }
      throw const ApiException(
        message: 'Invalid response format received from server.',
      );
    });
  }

  Future<Vehicle> getVehicleById(int id) {
    return _guard(() async {
      final response = await _apiClient.get(AppConfig.vehicleByIdEndpoint(id));
      return _parseVehicle(response.data);
    });
  }

  Future<Vehicle> createVehicle(CreateVehicleRequest request) {
    return _guard(() async {
      final response = await _apiClient.post(
        AppConfig.vehiclesEndpoint,
        data: request.toJson(),
      );
      return _parseVehicle(response.data);
    });
  }

  Future<Vehicle> updateVehicle(int id, UpdateVehicleRequest request) {
    return _guard(() async {
      final response = await _apiClient.put(
        AppConfig.vehicleByIdEndpoint(id),
        data: request.toJson(),
      );
      return _parseVehicle(response.data);
    });
  }

  Future<Vehicle> updateVehicleStatus(
    int id,
    UpdateVehicleStatusRequest request,
  ) {
    return _guard(() async {
      final response = await _apiClient.patch(
        AppConfig.vehicleStatusEndpoint(id),
        data: request.toJson(),
      );
      return _parseVehicle(response.data);
    });
  }

  Future<Vehicle> assignDriver(int vehicleId, AssignDriverRequest request) {
    return _guard(() async {
      final response = await _apiClient.put(
        AppConfig.vehicleDriverEndpoint(vehicleId),
        data: request.toJson(),
      );
      return _parseVehicle(response.data);
    });
  }

  Future<Vehicle> unassignDriver(int vehicleId) {
    return _guard(() async {
      final response = await _apiClient.delete(
        AppConfig.vehicleDriverEndpoint(vehicleId),
      );
      return _parseVehicle(response.data);
    });
  }

  Future<void> deleteVehicle(int id) {
    return _guard(() async {
      await _apiClient.delete(AppConfig.vehicleByIdEndpoint(id));
    });
  }
}

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return VehicleRepository(apiClient);
});
