import 'package:crm_flutter/local_storage/local_storage.dart';
import 'package:crm_flutter/notifications/notifications_controller.dart';
import 'package:crm_flutter/pages/Auth/LoginPage.dart';
import 'package:crm_flutter/pages/bottom_navigation_bar/BottomNavigationBarPage.dart';
import 'package:get/get.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();

    checkLogin();
  }

  Future<void> checkLogin() async {
    // [AUTH-ISSUE][HIGH] Blind Presence-Only Auth Guard: Hardcoded 2s delay and only checks `token != null && token.isNotEmpty` with no JWT expiry (`exp`) or `/me` backend validation; an expired token enters `BottomNavigationBarPage` + starts polling before crashing into concurrent 401s.
    await Future.delayed(const Duration(seconds: 2));

    final token = LocalStorage.sharedPreferences?.getString("token");

    if (token != null && token.isNotEmpty) {
      if (Get.isRegistered<NotificationController>()) {
        Get.find<NotificationController>().startNotificationPolling();
      } else {
      }

      Get.offAll(() => BottomNavigationBarPage());
    } else {
      Get.offAll(() => const LoginPage());
    }
  }
}
