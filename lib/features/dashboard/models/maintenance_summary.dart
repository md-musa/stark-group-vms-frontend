class RecentMaintenanceRecord {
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

  const RecentMaintenanceRecord({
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

  factory RecentMaintenanceRecord.fromJson(Map<String, dynamic> json) {
    return RecentMaintenanceRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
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
}

class MaintenanceSummary {
  final int totalRecords;
  final double totalCost;
  final int currentMonthRecords;
  final double currentMonthCost;
  final DateTime? currentMonthStart;
  final DateTime? currentMonthEnd;
  final List<RecentMaintenanceRecord> recentRecords;

  const MaintenanceSummary({
    required this.totalRecords,
    required this.totalCost,
    required this.currentMonthRecords,
    required this.currentMonthCost,
    this.currentMonthStart,
    this.currentMonthEnd,
    required this.recentRecords,
  });

  factory MaintenanceSummary.fromJson(Map<String, dynamic> json) {
    final rawRecords = json['recentRecords'];
    final records = rawRecords is List
        ? rawRecords
              .whereType<Map<String, dynamic>>()
              .map(RecentMaintenanceRecord.fromJson)
              .toList()
        : <RecentMaintenanceRecord>[];

    return MaintenanceSummary(
      totalRecords: (json['totalRecords'] as num?)?.toInt() ?? 0,
      totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0.0,
      currentMonthRecords:
          (json['currentMonthRecords'] as num?)?.toInt() ?? 0,
      currentMonthCost:
          (json['currentMonthCost'] as num?)?.toDouble() ?? 0.0,
      currentMonthStart: json['currentMonthStart'] != null
          ? DateTime.tryParse(json['currentMonthStart'] as String)
          : null,
      currentMonthEnd: json['currentMonthEnd'] != null
          ? DateTime.tryParse(json['currentMonthEnd'] as String)
          : null,
      recentRecords: records,
    );
  }
}
