import 'package:frontend/features/drivers/models/driver_status.dart';
import 'package:intl/intl.dart';

class Driver {
  final int id;
  final String name;
  final String phone;
  final String? email;
  final String licenseNumber;
  final DateTime? licenseExpiryDate;
  final String? address;
  final DriverStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Driver({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.licenseNumber,
    this.licenseExpiryDate,
    this.address,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      licenseNumber: json['licenseNumber'] as String? ?? '',
      licenseExpiryDate: json['licenseExpiryDate'] != null
          ? DateTime.tryParse(json['licenseExpiryDate'] as String)
          : null,
      address: json['address'] as String?,
      status: DriverStatus.fromString(json['status'] as String?),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      if (email != null) 'email': email,
      'licenseNumber': licenseNumber,
      if (licenseExpiryDate != null)
        'licenseExpiryDate': DateFormat('yyyy-MM-dd').format(licenseExpiryDate!),
      if (address != null) 'address': address,
      'status': status.value,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }
}
