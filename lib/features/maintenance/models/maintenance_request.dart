import 'package:intl/intl.dart';

String? _normalizeOptionalText(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Map<String, dynamic> _maintenancePayloadToJson({
  required String maintenanceType,
  required DateTime maintenanceDate,
  required double cost,
  String? workshop,
  String? vendor,
  String? notes,
}) {
  return {
    'maintenanceType': maintenanceType.trim(),
    'maintenanceDate': DateFormat('yyyy-MM-dd').format(maintenanceDate),
    'cost': double.parse(cost.toStringAsFixed(2)),
    'workshop': _normalizeOptionalText(workshop),
    'vendor': _normalizeOptionalText(vendor),
    'notes': _normalizeOptionalText(notes),
  };
}

class CreateMaintenanceRecordRequest {
  final String maintenanceType;
  final DateTime maintenanceDate;
  final double cost;
  final String? workshop;
  final String? vendor;
  final String? notes;

  const CreateMaintenanceRecordRequest({
    required this.maintenanceType,
    required this.maintenanceDate,
    required this.cost,
    this.workshop,
    this.vendor,
    this.notes,
  });

  Map<String, dynamic> toJson() => _maintenancePayloadToJson(
    maintenanceType: maintenanceType,
    maintenanceDate: maintenanceDate,
    cost: cost,
    workshop: workshop,
    vendor: vendor,
    notes: notes,
  );
}

class UpdateMaintenanceRecordRequest {
  final String maintenanceType;
  final DateTime maintenanceDate;
  final double cost;
  final String? workshop;
  final String? vendor;
  final String? notes;

  const UpdateMaintenanceRecordRequest({
    required this.maintenanceType,
    required this.maintenanceDate,
    required this.cost,
    this.workshop,
    this.vendor,
    this.notes,
  });

  Map<String, dynamic> toJson() => _maintenancePayloadToJson(
    maintenanceType: maintenanceType,
    maintenanceDate: maintenanceDate,
    cost: cost,
    workshop: workshop,
    vendor: vendor,
    notes: notes,
  );
}
