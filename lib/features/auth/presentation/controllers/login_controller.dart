import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/core/error/api_exception.dart';
import 'package:crm_flutter/features/auth/domain/usecases/login_usecase.dart';

/// Route-scoped UI controller for `LoginPage`.
///
/// Manages only UI state (`isLoading`, `isPasswordHidden`, `errorMessage`,
/// and text controllers). Delegates authentication to [LoginUseCase] and
/// returns a `bool` result so the View handles SnackBars and navigation safely.
class LoginController extends GetxController {
  final LoginUseCase _loginUseCase;

  LoginController({required LoginUseCase loginUseCase})
      : _loginUseCase = loginUseCase;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxBool isPasswordHidden = true.obs;
  final RxnString errorMessage = RxnString();

  /// Toggles password visibility on `LoginPage`.
  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  /// Pre-fills the email field (e.g., when returning from a successful Sign-Up).
  void prefillEmail(String email) {
    final String trimmed = email.trim();
    if (trimmed.isNotEmpty) {
      emailController.text = trimmed;
    }
  }

  /// Executes login via [LoginUseCase].
  ///
  /// Returns `true` on success, or `false` if already loading or if an error
  /// occurred (with [errorMessage] populated for the UI to display).
  Future<bool> submitLogin() async {
    if (isLoading.value) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitLogin_blocked | reason=already_loading');
      }
      return false;
    }

    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-CTRL] submitLogin_start | email=${emailController.text.trim()}');
    }
    errorMessage.value = null;
    isLoading.value = true;

    try {
      await _loginUseCase(
        email: emailController.text,
        password: passwordController.text,
      );
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitLogin_success | result=true');
      }
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitLogin_failed | errorMessage=${e.message}');
      }
      return false;
    } catch (_) {
      errorMessage.value = 'Something went wrong. Please try again.';
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-CTRL] submitLogin_failed | errorMessage=${errorMessage.value}');
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}