import 'package:frontend/features/auth/models/auth_role.dart';

class AuthUser {
  final int id;
  final String email;
  final AuthRole role;
  final bool enabled;
  final DateTime? createdAt;

  const AuthUser({
    required this.id,
    required this.email,
    required this.role,
    required this.enabled,
    this.createdAt,
  });

  bool get isSuperAdmin => role.isSuperAdmin;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num).toInt(),
      email: json['email'] as String? ?? '',
      role: AuthRole.fromString(json['role'] as String?),
      enabled: json['enabled'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'role': role.value,
      'enabled': enabled,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }
}
