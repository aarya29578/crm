import 'package:crm_flutter/features/auth/domain/repositories/auth_repository.dart';

/// Pure Dart use case for registering a new CRM user account.
class RegisterUseCase {
  final AuthRepository _repository;

  const RegisterUseCase(this._repository);

  /// Sanitizes user profile inputs (trimming [name], [email], and optional
  /// [phone], while keeping [password] untouched) and delegates registration
  /// to [AuthRepository].
  Future<void> call({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    final String? trimmedPhone = phone?.trim();
    final String? normalizedPhone =
        (trimmedPhone != null && trimmedPhone.isNotEmpty) ? trimmedPhone : null;

    return _repository.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
      phone: normalizedPhone,
    );
  }
}