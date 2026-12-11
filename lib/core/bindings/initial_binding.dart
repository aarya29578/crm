import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crm_flutter/api/dio_api.dart';
import 'package:crm_flutter/api/dio_util.dart';
import 'package:crm_flutter/common_widgets/notificationService.dart';
import 'package:crm_flutter/core/network/dio_client.dart';
import 'package:crm_flutter/core/routes/app_routes.dart';
import 'package:crm_flutter/core/session/session_manager.dart';
import 'package:crm_flutter/core/storage/token_storage.dart';
import 'package:crm_flutter/core/storage/user_prefs_storage.dart';
import 'package:crm_flutter/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:crm_flutter/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:crm_flutter/features/auth/domain/repositories/auth_repository.dart';
import 'package:crm_flutter/features/auth/domain/usecases/login_usecase.dart';
import 'package:crm_flutter/features/auth/domain/usecases/logout_usecase.dart';
import 'package:crm_flutter/features/auth/domain/usecases/register_usecase.dart';
import 'package:crm_flutter/helper/call_helper.dart';
import 'package:crm_flutter/local_storage/up_coming_followups_controller.dart';
import 'package:crm_flutter/notifications/notifications_controller.dart';
import 'package:crm_flutter/pages/Allocations/WhatsappSMS/whatsapp_sms_controller.dart';
import 'package:crm_flutter/pages/Allocations/allocations_controller.dart';
import 'package:crm_flutter/pages/SplashController.dart';
import 'package:crm_flutter/pages/lead_details/LeadDetailsController.dart';
import 'package:crm_flutter/services/incoming_call_service.dart';
import 'package:crm_flutter/pages/home/HomeController.dart';

/// App-wide dependency registration executed once when [GetMaterialApp] mounts.
///
/// Registers Clean Architecture core/auth singletons alongside legacy
/// controllers during the Strangler-Fig migration.
class InitialBinding extends Bindings {
  final SharedPreferences prefs;

  InitialBinding({required this.prefs});

  @override
  void dependencies() {
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][BINDING] dependencies_start | registering=core_and_auth');
    }
    // 1. Storage layer
    final TokenStorage tokenStorage = Get.put<TokenStorage>(
      TokenStorage(),
      permanent: true,
    );
    final UserPrefsStorage userPrefsStorage = Get.put<UserPrefsStorage>(
      UserPrefsStorage(prefs),
      permanent: true,
    );

    // 2. Session layer (handles both manual logout and 401 expiry cleanup)
    final SessionManager sessionManager = Get.put<SessionManager>(
      SessionManager(
        tokenStorage: tokenStorage,
        userPrefsStorage: userPrefsStorage,
        onSessionCleared: _handleSessionCleared,
      ),
      permanent: true,
    );

    // 3. Network layer + Strangler-Fig bridge for legacy DioUtil callers
    final DioClient dioClient = Get.put<DioClient>(
      DioClient(
        sessionManager: sessionManager,
        // Prefer live campaign filter from HomeController when mounted;
        // fall back to persisted default campaign ID before Home loads.
        campaignProvider: () {
          if (Get.isRegistered<HomeController>()) {
            return Get.find<HomeController>().selectedCampaignId;
          }
          return userPrefsStorage.userCampaign;
        },
      ),
      permanent: true,
    );
    
    DioUtil.attachClient(dioClient);

    // 4. Auth Data layer (registered under abstract interfaces)
    final AuthRemoteDataSource authRemoteDataSource =
        Get.put<AuthRemoteDataSource>(
          AuthRemoteDataSourceImpl(dioClient.dio),
          permanent: true,
        );
    final AuthRepository authRepository = Get.put<AuthRepository>(
      AuthRepositoryImpl(
        remoteDataSource: authRemoteDataSource,
        sessionManager: sessionManager,
      ),
      permanent: true,
    );

    // 5. Auth Domain Use Cases (consumed by LoginBinding, RegisterBinding, Logout)
    Get.put<LoginUseCase>(LoginUseCase(authRepository), permanent: true);
    Get.put<RegisterUseCase>(RegisterUseCase(authRepository), permanent: true);
    Get.put<LogoutUseCase>(LogoutUseCase(authRepository), permanent: true);

    // 6. Legacy controllers kept alive during Strangler-Fig migration
    Get.put<SplashController>(SplashController());
    Get.put<DioApi>(DioApi());
    Get.put<AllocationController>(AllocationController());
    Get.put<Leaddetailscontroller>(Leaddetailscontroller());
    Get.put<NotificationService>(NotificationService());
    Get.put<NotificationController>(NotificationController(), permanent: true);
    Get.put<WhatsappSmsController>(WhatsappSmsController());
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][BINDING] dependencies_complete | dioUtilBridged=true');
    }
  }

  /// Centralized cleanup invoked after [SessionManager.clearSession] wipes
  /// encrypted tokens and session preferences.
  Future<void> _handleSessionCleared({required bool isExpired}) async {
    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][TEARDOWN] session_cleared_start | isExpired=$isExpired, currentRoute=${Get.currentRoute}',
      );
    }
    // Stop background notification polling & clear cached IDs
    if (Get.isRegistered<NotificationController>()) {
      final NotificationController notificationController =
          Get.find<NotificationController>();
      notificationController.stopNotificationPolling();
      notificationController.clearKnownNotificationIds();
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][TEARDOWN] notification_controller_stopped | clearedKnownIds=true');
      }
    }

    // Cancel scheduled local notifications
    await NotificationService.cancelAllScheduledNotifications();

    // Stop follow-up background timer if mounted
    if (Get.isRegistered<FollowUpController>()) {
      await Get.find<FollowUpController>().stop();
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][TEARDOWN] followup_controller_stopped | stopped=true');
      }
    }

    // WHAT: Tears down active outbound call listener/recording and resets
    //       in-memory incoming-call deduplication and pending call state.
    // WHY: Ensures zero background call listeners or previous agent call state
    //      survive manual logout or HTTP 401 session expiry.
    // WHAT breaks: Skipping this leaves PhoneState.stream active while logged out
    //              and leaks Agent A's call cache into Agent B's session.
    await CallHelper.dispose();
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][TEARDOWN] call_helper_disposed | disposed=true');
    }
    IncomingCallService.reset();
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][TEARDOWN] incoming_call_service_reset | reset=true');
    }

    // WHAT: Single guarded redirect to LoginPage passing a plain flag for 401s.
    // WHY: LoginPage reads `sessionExpired` in initState() and renders its own
    //      SnackBar (keeps UI out of InitialBinding; guard prevents 401 loops).
    // WHAT breaks: A duplicate redirect without arguments runs first and silently
    //              drops the `sessionExpired` flag on HTTP 401 expiry.
    
    if (Get.currentRoute != AppRoutes.login) {
      // WHAT: Deletes HomeController on logout / 401 expiry.
      // WHY: Wipes Agent A's selectedCampaigns and dashboard cache so Agent B
      //      starts with a fresh HomeController when MainPage/HomePage mounts.
      if (Get.isRegistered<HomeController>()) {
        Get.delete<HomeController>(force: true);
        if (kDebugMode) {
          debugPrint('[AUTH-TRACE][TEARDOWN] home_controller_deleted | force=true');
        }
      }
      if (kDebugMode) {
        debugPrint(
          '[AUTH-TRACE][TEARDOWN] redirect_to_login | executed=true, sessionExpired=$isExpired',
        );
      }
      Get.offAllNamed<void>(
        AppRoutes.login,
        arguments: isExpired ? <String, bool>{'sessionExpired': true} : null,
      );
    } else {
      if (kDebugMode) {
        debugPrint(
          '[AUTH-TRACE][TEARDOWN] redirect_to_login | executed=false, reason=already_on_login',
        );
      }
    }
  }
}
