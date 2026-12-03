import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:crm_flutter/access_storage/access_storage.dart';
import 'package:crm_flutter/local_storage/local_storage.dart';
import 'package:crm_flutter/pages/Auth/LoginPage.dart';
import 'package:crm_flutter/widgets/poppups/poppups.dart';
import 'package:crm_flutter/pages/home/HomeController.dart';
import 'package:get/get.dart';

class DioUtil {
  static late Dio dio;

  static Future init() async {
    // [AUTH-ISSUE][HIGH] Bare Dio Client & Missing Refresh Client: No `BaseOptions` (`baseUrl`, `connectTimeout`, `receiveTimeout`, `sendTimeout`, JSON headers), no `kDebugMode`-guarded `LogInterceptor`, and no separate interceptor-free `refreshDio`.
    dio = Dio()
      ..interceptors.add(
        // [AUTH-ISSUE][CRITICAL] No QueuedInterceptor / 401 Concurrency Guard: Concurrent 401 responses trigger N parallel token removals and N `Get.offAll(LoginPage())` calls; no `isRetry` or serialized refresh guard.
        InterceptorsWrapper(
          onRequest:
              (
                RequestOptions requestOptions,
                RequestInterceptorHandler requestInterceptorHandler,
              ) async {
                if (requestOptions.uri.toString().contains(
                  'customer/contacts',
                )) {
                } else {
                }

                // [AUTH-ISSUE][HIGH] Public Auth Routes Not Excluded & Force-Unwrap: Uses `LocalStorage.sharedPreferences!` and blindly attaches stale `Authorization: Bearer` headers and `HomeController.selectedCampaignId` query params to `/auth/login` and `/auth/signup`.
                var token = LocalStorage.sharedPreferences!.getString("token");

                if (token != null) {
                  requestOptions.headers['Authorization'] = "Bearer $token";
                }
                
                try {
                  if (Get.isRegistered<HomeController>()) {
                    final homeController = Get.find<HomeController>();
                    final selectedCampaignId =
                        homeController.selectedCampaignId;

                    if (selectedCampaignId != null &&
                        selectedCampaignId.isNotEmpty &&
                        !requestOptions.uri.path.contains('/campaign/all')) {
                      if (!requestOptions.queryParameters.containsKey(
                        'campaign',
                      )) {
                        requestOptions.queryParameters['campaign'] =
                            selectedCampaignId;
                      }
                    }
                  }
                } catch (e) {
                }

                if (kDebugMode &&
                    requestOptions.uri.path.endsWith('/lead/followup/missed')) {
                  final diagnosticQuery = requestOptions.queryParameters.map(
                    (key, value) => MapEntry(
                      key,
                      key == 'search' ? '<redacted>' : value.toString(),
                    ),
                  );
                  final diagnosticUri = requestOptions.uri.replace(
                    queryParameters: diagnosticQuery,
                  );
                }

                requestInterceptorHandler.next(requestOptions);
              },
          onResponse: (e, handler) {
            // [AUTH-ISSUE][CRITICAL] Incomplete 401 Teardown & Infinite Polling Loop: Only removes `'token'` and calls `Get.offAll(LoginPage())` (widget-instance anti-pattern). Leaves `NotificationController`'s 30s timer running (firing 401s every 30s and resetting `LoginPage` mid-typing) and leaks all other user storage keys/controllers. Also collides with `401` invalid-credential responses on `/auth/login`.
            if (e.statusCode == 401) {
              LocalStorage.sharedPreferences!.remove('token');
              Get.offAll(LoginPage());
            }

            // [AUTH-ISSUE][MEDIUM] Dead Error Popup & UI in Network Layer: Reads unattached `AccessStorageController.navigatorKey.currentContext` (always null); networking interceptors should stay UI-agnostic.
            if (e.statusCode != 200 && e.statusCode != 201) {
              final context =
                  AccessStorageController.navigatorKey.currentContext;
              if (context != null) {
                if (e.statusCode == 500) {
                  errorPopup(context, 'Server Error!!');
                } else {
                  final detail = e.data is Map ? e.data['detail'] : null;
                  errorPopup(context, detail ?? 'Something went wrong');
                }
              }
            }

            handler.next(e);
          },
          onError: (error, req) {
            if (kDebugMode &&
                error.requestOptions.uri.path.endsWith(
                  '/lead/followup/missed',
                )) {
            }

            // [AUTH-ISSUE][CRITICAL] Incomplete 401 Teardown & Infinite Polling Loop: Only removes `'token'` and calls `Get.offAll(LoginPage())` (widget-instance anti-pattern). Leaves `NotificationController`'s 30s timer running (firing 401s every 30s and resetting `LoginPage` mid-typing) and leaks all other user storage keys/controllers. Also collides with `401` invalid-credential responses on `/auth/login`.
            if (error.response?.statusCode == 401) {
              LocalStorage.sharedPreferences!.remove('token');
              Get.offAll(LoginPage());
            }

            // [AUTH-ISSUE][MEDIUM] Dead Error Popup & UI in Network Layer: Reads unattached `AccessStorageController.navigatorKey.currentContext` (always null); networking interceptors should stay UI-agnostic.
            final context = AccessStorageController.navigatorKey.currentContext;
            if (context != null) {
              errorPopup(context, error.toString());
            }

            req.next(error);
          },
        ),
      );
  }
}
