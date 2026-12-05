enum AuthRole {
  superAdmin('SUPER_ADMIN', 'Super Admin'),
  admin('ADMIN', 'Admin');

  final String value;
  final String label;

  const AuthRole(this.value, this.label);

  bool get isSuperAdmin => this == AuthRole.superAdmin;

  static AuthRole fromString(String? raw) {
    if (raw == null) return AuthRole.admin;
    final normalized = raw.trim().toUpperCase();
    for (final role in AuthRole.values) {
      if (role.value == normalized) {
        return role;
      }
    }
    return AuthRole.admin;
  }
}
