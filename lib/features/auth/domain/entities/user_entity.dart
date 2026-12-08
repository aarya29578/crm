/// Pure Dart domain entity representing an authenticated CRM user.
///
/// Contains NO Flutter, GetX, Dio, or JSON serialization code.
class UserEntity {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? role;
  final List<String> permissions;
  final String? tenant;
  final String? campaign;

  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role,
    this.permissions = const <String>[],
    this.tenant,
    this.campaign,
  });

  /// Convenience helper to check whether the user has a specific permission.
  bool hasPermission(String permission) => permissions.contains(permission);

  @override
  String toString() {
    return 'UserEntity(id: $id, name: $name, email: $email, '
        'role: $role, tenant: $tenant, campaign: $campaign, '
        'permissionsCount: ${permissions.length})';
  }
}