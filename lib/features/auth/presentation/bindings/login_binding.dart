import 'package:get/get.dart';

import 'package:crm_flutter/features/auth/domain/usecases/login_usecase.dart';
import 'package:crm_flutter/features/auth/presentation/controllers/login_controller.dart';

/// Route-scoped binding for `LoginPage` (`AppRoutes.login`).
///
/// Creates a fresh [LoginController] when `/login` opens and lets GetX
/// automatically dispose it (and its `TextEditingController`s) once the user
/// navigates away.
class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoginController>(
      () => LoginController(
        loginUseCase: Get.find<LoginUseCase>(),
      ),
    );
  }
}