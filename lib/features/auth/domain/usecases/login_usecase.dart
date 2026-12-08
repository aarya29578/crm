import 'package:crm_flutter/features/auth/domain/entities/auth_session_entity.dart';
import 'package:crm_flutter/features/auth/domain/repositories/auth_repository.dart';

/// Pure Dart use case for authenticating an existing CRM user.
class LoginUseCase {
  final AuthRepository _repository;

  const LoginUseCase(this._repository);

  /// Trims whitespace from [email] (never from [password]) and delegates
  /// authentication to [AuthRepository].
  Future<AuthSessionEntity> call({
    required String email,
    required String password,
  }) {
    return _repository.login(
      email: email.trim(),
      password: password,
    );
  }
}