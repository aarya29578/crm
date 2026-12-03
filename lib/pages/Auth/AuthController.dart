import 'package:crm_flutter/api/dio_api.dart';
import 'package:crm_flutter/common_widgets/notificationService.dart';
import 'package:crm_flutter/local_storage/local_storage.dart';
import 'package:crm_flutter/local_storage/up_coming_followups_controller.dart';
import 'package:crm_flutter/notifications/notifications_controller.dart';
import 'package:crm_flutter/pages/Auth/LoginPage.dart';
import 'package:crm_flutter/pages/bottom_navigation_bar/BottomNavigationBarPage.dart';
import 'package:crm_flutter/widgets/poppups/poppups.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class AuthController extends GetxController {
  // [AUTH-ISSUE][LOW] Inverted State Naming & Unreset Mode: `showPass` actually means `obscurePassword`; `isLogin` is never reset to `true` on logout even though this controller is `permanent: true`.
  RxBool isLogin = true.obs;
  RxBool showPass = true.obs;

  // [AUTH-ISSUE][LOW] Unused Dead Method: `isLoggedIn()` has no callers in the codebase.
  Future<bool> isLoggedIn() async {
    final token = LocalStorage.sharedPreferences?.getString('token');

    return token != null && token.isNotEmpty;
  }

  Future<void> requestRequiredPermissions() async {
    final statuses = await [
      Permission.phone,
      Permission.contacts,
    ].request();
  }

  // [AUTH-ISSUE][CRITICAL] Swallowed Sign-Up Errors & TypeError Crash: `DioApi.register()` returns `e.toString()` (String) on error or `null` on HTTP 200; indexing `response['status']` throws `_TypeError`/`NoSuchMethodError`, which `catch (e)` swallows silently with zero UI feedback.
  // [AUTH-ISSUE][HIGH] Discarded Registration Token & User Data: Backend returns a valid JWT + user/role/permissions on `/auth/signup`, but this method ignores them and forces manual re-login.
  // [AUTH-ISSUE][HIGH] Architecture Violation & Unsafe BuildContext: Passes `BuildContext` into controller and calls UI `successPopup(context, ...)` after an `await` gap (`use_build_context_synchronously` crash risk if widget unmounts).
  Future register(data, context) async {
    try {
      final response = await DioApi().register(data);

      if (response['status'] == "success") {
        isLogin.value = true;

        successPopup(context, "User registered Successfully.");
      }
    } catch (e) {
    }
  }

  // [AUTH-ISSUE][HIGH] Missing Non-Success Branch & Optional Token Guard: No `else` branch if `response['status'] != "success"` (fails silently), and navigation runs even if `response['token']` is null.
  // [AUTH-ISSUE][CRITICAL] Plain-Text Token Storage & Discarded Claims: Saves 7-day JWT into unencrypted `SharedPreferences` and discards `user.role`, `user.permissions`, `user.tenant`, `user.email` (no typed `AuthResponseModel`).
  // [AUTH-ISSUE][HIGH] Stale Cross-Account Storage Pollution: Conditional `if (campaignName != null)` / `if (phone != null)` skips `.remove()` when a new user lacks those fields, leaking the previous user's values.
  // [AUTH-ISSUE][MEDIUM] Phone Stored as Integer: `setInt('phone_number', int.tryParse(phone) ?? 0)` strips leading zeroes and saves `0` for formatted numbers (e.g., `+91 ...`).
  // [AUTH-ISSUE][MEDIUM] Unused Context Param & Force-Unwrapped `Get.context!`: Accepts `context` parameter but ignores it, force-unwrapping `Get.context!` 5 times across snackbars.
  // [AUTH-ISSUE][MEDIUM] FollowUpController Timing Asymmetry: `Get.isRegistered<FollowUpController>()` is false on first cold-start login (registered later in `BottomNavigationBarPage`) but true on re-login.
  // [AUTH-ISSUE][HIGH] Broken Error Mapping: Maps `400` -> `"User not found!"`, `404` -> `"Incorrect email or password!"`, and lumps `401`, `403`, `500`, and offline/timeout (`status == null`) into `"Server error"`.
  Future login(data, context) async {
    try {
      final response = await DioApi().login(data);

      if (response['status'] == "success") {
        final token = response['token'];

        if (token != null) {
          await LocalStorage.sharedPreferences!.setString('token', token);
        }

        final userName = response['user']?['name'];

        if (userName != null) {
          await LocalStorage.sharedPreferences!.setString(
            'user_name',
            userName,
          );
        }

        final userId = response['user']?['id'] ?? response['user']?['_id'];

        if (userId != null) {
          await LocalStorage.sharedPreferences!.setString('user_Id', userId);
        }

        final campaignData = response['user']?['campaign'];

        String? campaignName;

        if (campaignData is List && campaignData.isNotEmpty) {
          campaignName = campaignData[0]['name'];
        } else if (campaignData is Map) {
          campaignName = campaignData['name'];
        }

        if (campaignName != null) {
          await LocalStorage.sharedPreferences!.setString(
            'user_campaign',
            campaignName,
          );
        }

        final phone = response['user']?['phone'];

        if (phone != null) {
          if (phone is int) {
            await LocalStorage.sharedPreferences!.setInt('phone_number', phone);
          } else if (phone is String) {
            await LocalStorage.sharedPreferences!.setInt(
              'phone_number',
              int.tryParse(phone) ?? 0,
            );
          } else if (phone is double) {
            await LocalStorage.sharedPreferences!.setInt(
              'phone_number',
              phone.toInt(),
            );
          }
        }

        ScaffoldMessenger.of(Get.context!).showSnackBar(
          const SnackBar(content: Text("User logged in Successfully")),
        );

        await Future.delayed(const Duration(milliseconds: 800));

        TextInput.finishAutofillContext();

        if (Get.isRegistered<FollowUpController>()) {
          await Get.find<FollowUpController>().init();
        }

        if (Get.isRegistered<NotificationController>()) {
          Get.find<NotificationController>().startNotificationPolling();
        } else {
        }

        await requestRequiredPermissions();

        Get.offAll(() => BottomNavigationBarPage());
      }
    }
    on DioException catch (e) {
      final status = e.response?.statusCode;

      if (status == 400) {
        ScaffoldMessenger.of(
          Get.context!,
        ).showSnackBar(const SnackBar(content: Text("User not found!")));
      } else if (status == 404) {
        ScaffoldMessenger.of(Get.context!).showSnackBar(
          const SnackBar(content: Text("Incorrect email or password!")),
        );
      } else {
        ScaffoldMessenger.of(
          Get.context!,
        ).showSnackBar(const SnackBar(content: Text("Server error")));
      }
    }
    catch (e, stackTrace) {
      ScaffoldMessenger.of(Get.context!).showSnackBar(
        SnackBar(content: Text("Something went wrong: ${e.toString()}")),
      );
    }
  }

  // [AUTH-ISSUE][HIGH] Incomplete Teardown & State Leaks: Clears only 5 `SharedPreferences` keys; leaks `pending_outbound_call` storage, `NotificationController` Rx lists/unreadCount, `HomeController` (`userId`, `selectedCampaigns`), other permanent controllers, and native call listeners (`CallHelper.dispose()`, `IncomingCallService`).
  Future<void> logout() async {
    try {
      try {
        final response = await DioApi().logout();
      } on DioException catch (e) {
      }

      if (Get.isRegistered<NotificationController>()) {
        Get.find<NotificationController>().stopNotificationPolling();

        Get.find<NotificationController>().clearKnownNotificationIds();
      }

      await NotificationService.cancelAllScheduledNotifications();

      if (Get.isRegistered<FollowUpController>()) {
        await Get.find<FollowUpController>().stop();
      }

      await LocalStorage.sharedPreferences?.remove('token');

      await LocalStorage.sharedPreferences?.remove('user_name');

      await LocalStorage.sharedPreferences?.remove('user_Id');

      await LocalStorage.sharedPreferences?.remove('user_campaign');

      await LocalStorage.sharedPreferences?.remove('phone_number');

      final token = LocalStorage.sharedPreferences?.getString('token');

      Get.offAll(() => const LoginPage());
    } catch (e) {
      Get.snackbar(
        "Logout Error",
        "Unable to logout. Please try again.",
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
