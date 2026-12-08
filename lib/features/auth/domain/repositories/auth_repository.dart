import 'package:crm_flutter/features/auth/domain/entities/auth_session_entity.dart';

/// Pure Dart contract defining all authentication operations for the CRM app.
///
/// The Domain and Presentation layers depend ONLY on this abstraction—never
/// on Dio, JSON models, or storage directly.
/// Concrete implementation lives in `data/repositories/auth_repository_impl.dart`.
abstract interface class AuthRepository {
  /// Authenticates a user with [email] and [password], persists the session
  /// via `SessionManager`, and returns the active [AuthSessionEntity].
  ///
  /// Throws `ApiException` on network or credential failure.
  Future<AuthSessionEntity> login({
    required String email,
    required String password,
  });

  /// Registers a new CRM user account.
  ///
  /// Throws `ApiException` on validation, duplicate-email, or network failure.
  Future<void> register({
    required String name,
    required String tenantName,
    required String email,
    required String password,
  });

  /// Ends the current session locally (and optionally notifies the backend
  /// when [callBackend] is `true`).
  Future<void> logout({bool callBackend = true});
}
