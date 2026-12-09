import 'package:get/get.dart';

import 'package:crm_flutter/features/auth/domain/usecases/register_usecase.dart';
import 'package:crm_flutter/features/auth/presentation/controllers/register_controller.dart';

/// Route-scoped binding for `SignUpPage` (`AppRoutes.signup`).
///
/// Creates a fresh [RegisterController] when `/signup` opens and automatically
/// disposes it when popping back to `LoginPage`.
class RegisterBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<RegisterController>(
      () => RegisterController(
        registerUseCase: Get.find<RegisterUseCase>(),
      ),
    );
  }
}