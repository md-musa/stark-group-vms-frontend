import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/maintenance/models/maintenance_query_params.dart';
import 'package:frontend/features/maintenance/models/maintenance_record.dart';
import 'package:frontend/features/maintenance/repositories/maintenance_repository.dart';
import 'package:frontend/shared/models/page_response.dart';

final maintenanceQueryParamsProvider = StateProvider.autoDispose
    .family<MaintenanceQueryParams, int>((ref, vehicleId) {
      return const MaintenanceQueryParams();
    });

final vehicleMaintenanceHistoryProvider = FutureProvider.autoDispose
    .family<PageResponse<MaintenanceRecord>, int>((ref, vehicleId) {
      final repository = ref.watch(maintenanceRepositoryProvider);
      final params = ref.watch(maintenanceQueryParamsProvider(vehicleId));
      return repository.getVehicleMaintenanceHistory(vehicleId, params);
    });

final maintenanceDetailProvider = FutureProvider.autoDispose
    .family<MaintenanceRecord, int>((ref, recordId) {
      final repository = ref.watch(maintenanceRepositoryProvider);
      return repository.getMaintenanceRecordById(recordId);
    });
