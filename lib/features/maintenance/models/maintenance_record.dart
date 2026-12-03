import 'package:intl/intl.dart';

final NumberFormat _maintenanceCurrencyFormat = NumberFormat.currency(
  locale: 'en_US',
  symbol: 'BDT ',
  decimalDigits: 2,
);

String formatMaintenanceCost(double amount) {
  return _maintenanceCurrencyFormat.format(amount);
}

class MaintenanceRecord {
  final int id;
  final int vehicleId;
  final String vehicleNumber;
  final String maintenanceType;
  final DateTime? maintenanceDate;
  final double cost;
  final String? workshop;
  final String? vendor;
  final String? notes;
  final DateTime? createdAt;

  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.maintenanceType,
    this.maintenanceDate,
    required this.cost,
    this.workshop,
    this.vendor,
    this.notes,
    this.createdAt,
  });

  String get formattedCost => formatMaintenanceCost(cost);

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    return MaintenanceRecord(
      id: (json['id'] as num).toInt(),
      vehicleId: (json['vehicleId'] as num?)?.toInt() ?? 0,
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      maintenanceType: json['maintenanceType'] as String? ?? '',
      maintenanceDate: json['maintenanceDate'] != null
          ? DateTime.tryParse(json['maintenanceDate'] as String)
          : null,
      cost: (json['cost'] as num?)?.toDouble() ?? 0.0,
      workshop: json['workshop'] as String?,
      vendor: json['vendor'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'vehicleNumber': vehicleNumber,
      'maintenanceType': maintenanceType,
      if (maintenanceDate != null)
        'maintenanceDate': DateFormat('yyyy-MM-dd').format(maintenanceDate!),
      'cost': cost,
      if (workshop != null) 'workshop': workshop,
      if (vendor != null) 'vendor': vendor,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }
}
