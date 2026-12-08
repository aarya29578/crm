import 'package:crm_flutter/features/auth/domain/entities/user_entity.dart';

/// Pure Dart domain entity representing a completed authentication session.
///
/// Designed to scale cleanly from the current single-JWT backend
/// ([refreshToken] == `null`) to a two-token architecture (access + refresh
/// tokens) without breaking callers.
class AuthSessionEntity {
  final String token;
  final String? refreshToken;
  final UserEntity user;

  const AuthSessionEntity({
    required this.token,
    this.refreshToken,
    required this.user,
  });

  /// Returns `true` only if the access token and user ID are both non-empty.
  /// Intentionally does not require [refreshToken] so single-JWT logins remain valid.
  bool get isValid => token.trim().isNotEmpty && user.id.trim().isNotEmpty;

  /// Returns `true` when the backend issued a non-empty refresh token.
  bool get hasRefreshToken =>
      refreshToken != null && refreshToken!.trim().isNotEmpty;

  @override
  String toString() {
    // Never log raw access or refresh tokens.
    return 'AuthSessionEntity('
        'token: [REDACTED], '
        'hasRefreshToken: $hasRefreshToken, '
        'user: $user)';
  }
}