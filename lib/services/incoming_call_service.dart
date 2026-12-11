import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/api/dio_api.dart';
import 'package:crm_flutter/common_widgets/call_storage.dart';
import 'package:crm_flutter/common_widgets/popup_after_call_ui.dart';
import 'package:crm_flutter/core/session/session_manager.dart';

class IncomingCallService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.crm_flutter/call',
  );

  static final DioApi _dioApi = DioApi();

  static bool isProcessingCall = false;
  static String? _lastHandledDeviceCallId;
  static DateTime? _lastHandledTime;
  static String? _lastHandledPhone;

  static void _log(String event) {
    // Old comments , before Nov 3 2026 Tuesday.
    // debugPrint(
    // '[incoming-call] ${DateTime.now().toIso8601String()} event=$event',
    // );
  }

  // WHAT: Clears all static incoming-call tracking and staged call data.
  // WHY: Called from InitialBinding._handleSessionCleared on logout / 401 expiry
  //      so Agent B never inherits Agent A's deduplication state or pending call.
  // WHAT breaks: Skipping this can cause the next logged-in user's incoming call
  //              to be wrongly debounced or carry stale PendingCallData.
  static void reset() {
    isProcessingCall = false;
    _lastHandledDeviceCallId = null;
    _lastHandledTime = null;
    _lastHandledPhone = null;
    PendingCallData.data = null;
    PendingCallData.outboundSessionId = null;
    _log('state_reset_on_logout');
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][CALL-GUARD] incoming_call_reset | clearedState=true');
    }
  }

  static void initialize() {
    _log('initialized');

    _channel.setMethodCallHandler((call) async {
      _log('method_channel_event_${call.method}');

      // WHAT: Defense-in-depth auth gate before handling any native call event.
      // WHY: MethodChannel stays registered for the app lifetime; this blocks
      //      unauthenticated `_dioApi.getAllLeads()` calls and CRM popups when
      //      the user is logged out or their JWT has expired.
      // WHAT breaks: Without this guard, an incoming phone call on LoginPage
      //              fires 401 API requests and can open dialogs over LoginPage.
      if (!Get.isRegistered<SessionManager>() ||
          !await Get.find<SessionManager>().hasValidSession()) {
        _log('ignored_unauthenticated_event_${call.method}');
        if (kDebugMode) {
          debugPrint(
            '[AUTH-TRACE][CALL-GUARD] incoming_call_blocked | method=${call.method}, reason=unauthenticated',
          );
        }
        return;
      }

      if (call.method == 'incomingCallEnded') {
        try {
          final data = Map<String, dynamic>.from(call.arguments);

          _log('incoming_call_received');

          final phoneNumber = data['phone_number']?.toString() ?? '';
          final deviceCallId = data['device_call_id']?.toString();

          if (phoneNumber.isEmpty) {
            _log('incoming_phone_number_missing');
            return;
          }

          // Debounce duplicate dispatches for the same call
          final now = DateTime.now();
          if (deviceCallId != null &&
              deviceCallId.isNotEmpty &&
              deviceCallId == _lastHandledDeviceCallId &&
              _lastHandledTime != null &&
              now.difference(_lastHandledTime!) < const Duration(seconds: 10)) {
            _log('duplicate_incoming_call_ignored');
            return;
          }

          if (isProcessingCall &&
              phoneNumber == _lastHandledPhone &&
              _lastHandledTime != null &&
              now.difference(_lastHandledTime!) < const Duration(seconds: 5)) {
            _log('incoming_call_already_in_processing');
            return;
          }

          isProcessingCall = true;
          _lastHandledDeviceCallId = deviceCallId;
          _lastHandledTime = now;
          _lastHandledPhone = phoneNumber;

          // Requirement 3: Ensure each incoming call starts with clean incoming-call data
          PendingCallData.data = null;
          PendingCallData.outboundSessionId = null;

          _log('incoming_phone_number_available');

          // ============================================
          // GET FLUTTER CONTEXT
          // ============================================

          final context = Get.context;

          if (context == null) {
            _log('flutter_context_unavailable');
            return;
          }

          // ============================================
          // FIRST POPUP
          // ============================================

          final isWorkRelated = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text(
                  "Call Related?",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                content: Text(
                  "Was this call work related?\n\n$phoneNumber",
                  style: const TextStyle(fontSize: 15),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    child: const Text(
                      "NO",
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(true);
                    },
                    child: const Text(
                      "YES",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              );
            },
          );

          // ============================================
          // NO → CLOSE
          // ============================================

          if (isWorkRelated != true) {
            _log('call_marked_not_work_related');
            PendingCallData.data = null;
            PendingCallData.outboundSessionId = null;
            return;
          }

          _log('call_marked_work_related');

          // ============================================
          // YES → FIND EXISTING LEAD
          // ============================================

          _log('lead_search_started');

          dynamic matchedLead;

          final incomingPhone = _normalizePhone(phoneNumber);

          // ============================================
          // GET ALL LEADS PAGE BY PAGE
          // ============================================

          int page = 1;
          int totalPages = 1;

          while (page <= totalPages && matchedLead == null) {
            _log('lead_search_page_requested');

            final leadsResponse = await _dioApi.getAllLeads(page: page);

            final leads = leadsResponse.data ?? [];

            _log('lead_search_page_received');

            // Get total pages from API response
            totalPages = leadsResponse.totalPages ?? 1;

            // ============================================
            // COMPARE PHONE NUMBERS
            // ============================================

            for (final lead in leads) {
              final leadPhone = _normalizePhone(lead.phone?.toString() ?? '');

              if (incomingPhone == leadPhone) {
                matchedLead = lead;
                _log('lead_match_found');

                break;
              }
            }

            page++;
          }

          // ============================================
          // CHECK MATCHED LEAD
          // ============================================

          if (matchedLead == null) {
            _log('lead_match_not_found');
            PendingCallData.data = null;
            PendingCallData.outboundSessionId = null;

            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("This number is not in the leads."),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }

            return;
          }

          if (matchedLead.sId == null) {
            _log('matched_lead_id_missing');
            PendingCallData.data = null;
            PendingCallData.outboundSessionId = null;
            return;
          }

          _log('lead_match_confirmed');

          // ============================================
          // PENDING CALL DATA
          // ============================================

          PendingCallData.data = {...data, "lead_id": matchedLead.sId};
          PendingCallData.outboundSessionId = null;

          _log('incoming_call_data_staged');

          // ============================================
          // YES → EXISTING CRM POPUP
          // ============================================

          final latestContext = Get.context;

          if (latestContext == null) {
            _log('crm_popup_context_unavailable');
            return;
          }

          _log('crm_popup_opening');

          await showDialog(
            context: latestContext,
            barrierDismissible: false,
            builder: (dialogContext) {
              return Dialog(
                insetPadding: const EdgeInsets.all(20),
                child: PopupAfterCallUi(
                  leadId: matchedLead.sId!,
                  stageName: matchedLead.leadStageId?.name,
                  isIncoming: true,
                ),
              );
            },
          );

          _log('crm_popup_closed');
        } catch (e) {
          _log('incoming_call_processing_failed_${e.runtimeType}');
        } finally {
          isProcessingCall = false;
        }
      }
    });
  }

  // ============================================
  // NORMALIZE PHONE NUMBER
  // ============================================

  static String _normalizePhone(String phone) {
    String normalized = phone.replaceAll(RegExp(r'\D'), '');

    if (normalized.length > 10) {
      normalized = normalized.substring(normalized.length - 10);
    }

    return normalized;
  }
}