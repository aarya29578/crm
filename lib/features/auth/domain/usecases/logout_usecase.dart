import 'package:crm_flutter/features/auth/domain/repositories/auth_repository.dart';

/// Pure Dart use case for ending the current user session.
class LogoutUseCase {
  final AuthRepository _repository;

  const LogoutUseCase(this._repository);

  /// Logs out locally and (by default) notifies the backend when
  /// [callBackend] is `true`.
  Future<void> call({bool callBackend = true}) {
    return _repository.logout(callBackend: callBackend);
  }
}