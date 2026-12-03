import 'package:frontend/features/vehicles/models/vehicle_enums.dart';

class UpdateVehicleStatusRequest {
  final VehicleStatus status;

  const UpdateVehicleStatusRequest({required this.status});

  Map<String, dynamic> toJson() {
    return {'status': status.value};
  }
}
