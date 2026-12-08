import 'package:crm_flutter/features/auth/domain/entities/user_entity.dart';

/// Data-layer model for the `user` object returned by `/auth/login`.
///
/// Normalizes polymorphic MongoDB/Mongoose JSON shapes (`_id` vs `id`,
/// numeric/string `phone`, populated `Map`/`List` for `campaign`, `role`,
/// `tenant`, and `permissions`) into a clean [UserEntity].
class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    super.phone,
    super.role,
    super.permissions = const <String>[],
    super.tenant,
    super.campaign,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final String id = _readString(json['id'] ?? json['_id']);
    final String name = _readString(json['name']);
    final String email = _readString(json['email']);

    return UserModel(
      id: id,
      name: name,
      email: email,
      phone: _parsePhone(json['phone']),
      role: _parseLabel(json['role']),
      permissions: _parsePermissions(json['permissions']),
      tenant: _parseLabel(json['tenant']),
      campaign: _parseLabel(json['campaign']),
    );
  }

  /// Extracts a trimmed non-null [String] (empty string if missing).
  static String _readString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  /// Handles `phone` arriving as `int`, `double` (e.g. `9876543210.0`),
  /// or `String`, normalizing empty values to `null`.
  static String? _parsePhone(dynamic value) {
    if (value == null) return null;
    if (value is int) return value.toString();
    if (value is double) return value.toInt().toString();
    final String trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Normalizes fields that may arrive as:
  /// - a plain `String` (e.g. `"Sales"`),
  /// - a populated `Map` (e.g. `{"_id": "...", "name": "Sales"}`), or
  /// - a non-empty `List` of either (e.g. `[{"name": "Campaign A"}]`).
  static String? _parseLabel(dynamic value) {
    if (value == null) return null;

    if (value is String) {
      final String trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    if (value is Map) {
      final dynamic candidate =
          value['name'] ?? value['title'] ?? value['id'] ?? value['_id'];
      if (candidate == null) return null;
      final String trimmed = candidate.toString().trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    if (value is List && value.isNotEmpty) {
      return _parseLabel(value.first);
    }

    final String fallback = value.toString().trim();
    return fallback.isEmpty ? null : fallback;
  }

  /// Normalizes `permissions` arriving as `List<String>` or `List`.
  static List<String> _parsePermissions(dynamic value) {
    if (value is! List) return const <String>[];

    final List<String> result = <String>[];
    for (final dynamic item in value) {
      final String? parsed = _parseLabel(item);
      if (parsed != null) {
        result.add(parsed);
      }
    }
    return List<String>.unmodifiable(result);
  }
}