import 'package:crm_flutter/features/auth/data/models/user_model.dart';
import 'package:crm_flutter/features/auth/domain/entities/auth_session_entity.dart';

/// Data-layer model for the top-level JSON response returned by `POST /auth/login`.
///
/// Scalable to a future two-token backend: parses optional `refreshToken`
/// (or `refresh_token`) when present, and cleanly keeps it `null` for the
/// current single-JWT backend.
class AuthResponseModel {
  final String status;
  final String token;
  final String? refreshToken;
  final UserModel user;
  final String? message;

  const AuthResponseModel({
    required this.status,
    required this.token,
    this.refreshToken,
    required this.user,
    this.message,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final String status = (json['status'] ?? '').toString().trim();
    final String token = (json['token'] ?? '').toString().trim();

    final dynamic rawRefresh = json['refreshToken'] ?? json['refresh_token'];
    final String? parsedRefresh = rawRefresh?.toString().trim();
    final String? refreshToken =
        (parsedRefresh != null && parsedRefresh.isNotEmpty)
            ? parsedRefresh
            : null;

    final dynamic rawUser = json['user'];
    if (rawUser is! Map) {
      throw const FormatException(
        'Invalid login response: missing or malformed "user" object.',
      );
    }

    final UserModel user = UserModel.fromJson(
      Map<String, dynamic>.from(rawUser),
    );

    final dynamic rawMessage = json['message'];
    final String? parsedMessage = rawMessage?.toString().trim();

    return AuthResponseModel(
      status: status,
      token: token,
      refreshToken: refreshToken,
      user: user,
      message: (parsedMessage != null && parsedMessage.isNotEmpty)
          ? parsedMessage
          : null,
    );
  }

  /// Returns `true` when the backend envelope indicates a successful login.
  bool get isSuccess => status.toLowerCase() == 'success';

  /// Converts this data-layer response into a pure Domain [AuthSessionEntity].
  AuthSessionEntity toSessionEntity() {
    return AuthSessionEntity(
      token: token,
      refreshToken: refreshToken,
      user: user,
    );
  }

  @override
  String toString() {
    // Never log raw access or refresh tokens.
    return 'AuthResponseModel('
        'status: $status, '
        'token: [REDACTED], '
        'hasRefreshToken: ${refreshToken != null}, '
        'user: $user, '
        'message: $message)';
  }
}