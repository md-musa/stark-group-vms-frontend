import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/drivers/models/driver.dart';
import 'package:frontend/features/drivers/models/driver_query_params.dart';
import 'package:frontend/features/drivers/repositories/driver_repository.dart';
import 'package:frontend/shared/models/page_response.dart';

final driverQueryParamsProvider = StateProvider<DriverQueryParams>((ref) {
  return const DriverQueryParams();
});

final driverListProvider = FutureProvider.autoDispose<PageResponse<Driver>>((
  ref,
) {
  final repository = ref.watch(driverRepositoryProvider);
  final params = ref.watch(driverQueryParamsProvider);
  return repository.getDrivers(params);
});

final driverDetailProvider = FutureProvider.autoDispose.family<Driver, int>((
  ref,
  id,
) {
  final repository = ref.watch(driverRepositoryProvider);
  return repository.getDriverById(id);
});
