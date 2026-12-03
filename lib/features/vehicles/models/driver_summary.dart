class DriverSummary {
  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? licenseNumber;
  final String status;

  const DriverSummary({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.licenseNumber,
    required this.status,
  });

  factory DriverSummary.fromJson(Map<String, dynamic> json) {
    return DriverSummary(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      licenseNumber: json['licenseNumber'] as String?,
      status: (json['status'] as String?) ?? 'ACTIVE',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (licenseNumber != null) 'licenseNumber': licenseNumber,
      'status': status,
    };
  }
}
