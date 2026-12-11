import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/core/error/api_exception.dart';
import 'package:crm_flutter/features/auth/domain/usecases/register_usecase.dart';

/// Route-scoped UI controller for `SignUpPage`.
///
/// Manages only Sign-Up UI state and delegates account creation to
/// [RegisterUseCase]. Keeps form inputs intact on failure so the user can
/// correct mistakes without re-typing everything.
class RegisterController extends GetxController {
  final RegisterUseCase _registerUseCase;

  RegisterController({required RegisterUseCase registerUseCase})
      : _registerUseCase = registerUseCase;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController tenantNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxBool isPasswordHidden = true.obs;
  final RxnString errorMessage = RxnString();

  /// Trimmed email entered by the user (handy for pre-filling `LoginPage` on success).
  String get trimmedEmail => emailController.text.trim();

  /// Toggles password visibility on `SignUpPage`.
  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  /// Executes registration via [RegisterUseCase].
  ///
  /// Returns `true` on success, or `false` if already loading or if an error
  /// occurred (with [errorMessage] populated for the UI to display).
  Future<bool> submitRegister() async {
    if (isLoading.value) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitRegister_blocked | reason=already_loading');
      }
      return false;
    }

    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-CTRL] submitRegister_start | email=$trimmedEmail');
    }
    errorMessage.value = null;
    isLoading.value = true;

    try {
      await _registerUseCase(
        name: nameController.text,
        tenantName: tenantNameController.text,
        email: emailController.text,
        password: passwordController.text,
      );
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitRegister_success | result=true');
      }
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitRegister_failed | errorMessage=${e.message}');
      }
      return false;
    } catch (_) {
      errorMessage.value = 'Something went wrong. Please try again.';
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitRegister_failed | errorMessage=${errorMessage.value}');
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    tenantNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}