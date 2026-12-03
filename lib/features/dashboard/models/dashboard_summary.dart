class DashboardSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int inactiveVehicles;
  final int maintenanceVehicles;
  final int totalDrivers;
  final int activeDrivers;
  final int inactiveDrivers;
  final int expiredDocuments;
  final int expiringSoonDocuments;
  final int totalMaintenanceRecords;
  final double totalMaintenanceCost;

  const DashboardSummary({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.inactiveVehicles,
    required this.maintenanceVehicles,
    required this.totalDrivers,
    required this.activeDrivers,
    required this.inactiveDrivers,
    required this.expiredDocuments,
    required this.expiringSoonDocuments,
    required this.totalMaintenanceRecords,
    required this.totalMaintenanceCost,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalVehicles: (json['totalVehicles'] as num?)?.toInt() ?? 0,
      activeVehicles: (json['activeVehicles'] as num?)?.toInt() ?? 0,
      inactiveVehicles: (json['inactiveVehicles'] as num?)?.toInt() ?? 0,
      maintenanceVehicles: (json['maintenanceVehicles'] as num?)?.toInt() ?? 0,
      totalDrivers: (json['totalDrivers'] as num?)?.toInt() ?? 0,
      activeDrivers: (json['activeDrivers'] as num?)?.toInt() ?? 0,
      inactiveDrivers: (json['inactiveDrivers'] as num?)?.toInt() ?? 0,
      expiredDocuments: (json['expiredDocuments'] as num?)?.toInt() ?? 0,
      expiringSoonDocuments:
          (json['expiringSoonDocuments'] as num?)?.toInt() ?? 0,
      totalMaintenanceRecords:
          (json['totalMaintenanceRecords'] as num?)?.toInt() ?? 0,
      totalMaintenanceCost:
          (json['totalMaintenanceCost'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
