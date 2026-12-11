import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/core/routes/app_routes.dart';
import 'package:crm_flutter/core/session/session_manager.dart';
import 'package:crm_flutter/notifications/notifications_controller.dart';

class SplashController extends GetxController {
  final SessionManager _sessionManager = Get.find<SessionManager>();

  @override
  void onReady() {
    super.onReady();
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][SPLASH] onReady_entered | calling=checkLogin');
    }
    checkLogin();
  }

  Future<void> checkLogin() async {
    final bool hasValidSession = await _sessionManager.hasValidSession();
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][SPLASH] session_checked | hasValidSession=$hasValidSession');
    }

    if (hasValidSession) {
      if (Get.isRegistered<NotificationController>()) {
        Get.find<NotificationController>().startNotificationPolling();
      }
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][SPLASH] navigate | target=${AppRoutes.home}');
      }
      Get.offAllNamed<void>(AppRoutes.home);
    } else {
      // Silently wipe any expired/corrupted token without triggering redirect callback
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][SPLASH] invalid_session | action=clearSession(notify=false), target=${AppRoutes.login}');
      }
      await _sessionManager.clearSession(isExpired: false, notify: false);
      Get.offAllNamed<void>(AppRoutes.login);
    }
  }
}