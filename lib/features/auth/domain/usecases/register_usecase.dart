import 'package:crm_flutter/features/auth/domain/repositories/auth_repository.dart';

/// Pure Dart use case for registering a new CRM user account.
class RegisterUseCase {
  final AuthRepository _repository;

  const RegisterUseCase(this._repository);

  /// Trims whitespace from [name], [tenantName], and [email] (never from
  /// [password]) and delegates registration to [AuthRepository].
  Future<void> call({
    required String name,
    required String tenantName,
    required String email,
    required String password,
  }) {
    return _repository.register(
      name: name.trim(),
      tenantName: tenantName.trim(),
      email: email.trim(),
      password: password,
    );
  }
}