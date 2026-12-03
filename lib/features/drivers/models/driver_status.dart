enum DriverStatus {
  active('ACTIVE', 'Active'),
  inactive('INACTIVE', 'Inactive');

  final String value;
  final String label;

  const DriverStatus(this.value, this.label);

  static DriverStatus fromString(String? value) {
    if (value == null) return DriverStatus.active;
    final normalized = value.trim().toUpperCase();
    return DriverStatus.values.firstWhere(
      (e) => e.value == normalized,
      orElse: () => DriverStatus.active,
    );
  }
}
