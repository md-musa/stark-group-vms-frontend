import 'package:frontend/features/drivers/models/driver_status.dart';
import 'package:intl/intl.dart';

class UpdateDriverRequest {
  final String name;
  final String phone;
  final String? email;
  final String licenseNumber;
  final DateTime? licenseExpiryDate;
  final String? address;
  final DriverStatus? status;

  const UpdateDriverRequest({
    required this.name,
    required this.phone,
    this.email,
    required this.licenseNumber,
    this.licenseExpiryDate,
    this.address,
    this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'phone': phone.trim(),
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      'licenseNumber': licenseNumber.trim(),
      if (licenseExpiryDate != null)
        'licenseExpiryDate': DateFormat('yyyy-MM-dd').format(licenseExpiryDate!),
      if (address != null && address!.trim().isNotEmpty)
        'address': address!.trim(),
      if (status != null) 'status': status!.value,
    };
  }
}
