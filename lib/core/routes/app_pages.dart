import 'package:get/get.dart';

import 'package:crm_flutter/core/routes/app_routes.dart';
import 'package:crm_flutter/features/auth/presentation/bindings/login_binding.dart';
import 'package:crm_flutter/features/auth/presentation/bindings/register_binding.dart';
import 'package:crm_flutter/features/auth/presentation/pages/login_page.dart';
import 'package:crm_flutter/features/auth/presentation/pages/signup_page.dart';
import 'package:crm_flutter/pages/SplashPage.dart';
import 'package:crm_flutter/pages/bottom_navigation_bar/BottomNavigationBarPage.dart';

/// Central GetX route table for Strangler-Fig named navigation.
///
/// Maps each route string in [AppRoutes] to its screen widget and
/// route-scoped [Bindings].
abstract final class AppPages {
  static const String initial = AppRoutes.splash;

  static final List<GetPage<dynamic>> routes = <GetPage<dynamic>>[
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashPage(),
    ),
    GetPage<void>(
      name: AppRoutes.login,
      page: () => const LoginPage(),
      binding: LoginBinding(),
    ),
    GetPage<String>(
      name: AppRoutes.signup,
      page: () => const SignUpPage(),
      binding: RegisterBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.home,
      page: () => BottomNavigationBarPage(),
    ),
  ];
}