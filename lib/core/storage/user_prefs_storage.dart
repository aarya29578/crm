import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Type-safe wrapper around SharedPreferences for non-sensitive user profile data.
///
/// Never stores secret auth tokens (those live in [TokenStorage]).
/// Eliminates raw key strings, `int` phone-number bugs, and `!` force-unwraps.
class UserPrefsStorage {
  // Private key constants: single source of truth for all profile keys.
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _userEmailKey = 'user_email';
  static const String _userPhoneKey = 'user_phone';
  static const String _userCampaignKey = 'user_campaign';
  static const String _userRoleKey = 'user_role';
  static const String _userTenantKey = 'user_tenant';
  static const String _userPermissionsKey = 'user_permissions';

  final SharedPreferences _prefs;

  // Non-nullable SharedPreferences injected from main.dart at startup.
  UserPrefsStorage(this._prefs);

  // --- Synchronous Getters (fast reads from RAM) ---

  String? get userId => _prefs.getString(_userIdKey);
  String? get userName => _prefs.getString(_userNameKey);
  String? get userEmail => _prefs.getString(_userEmailKey);
  String? get userPhone => _prefs.getString(_userPhoneKey);
  String? get userCampaign => _prefs.getString(_userCampaignKey);
  String? get userRole => _prefs.getString(_userRoleKey);
  String? get userTenant => _prefs.getString(_userTenantKey);

  // --- Safe Display Getters (reusable across Profile, Drawer, Home) ---

  String get displayName {
    final String cleaned = (userName ?? '').trim();
    return cleaned.isNotEmpty ? cleaned : 'User';
  }

  String get avatarInitial {
    final String cleaned = (userName ?? '').trim();
    return cleaned.isNotEmpty ? cleaned[0].toUpperCase() : 'U';
  }

  String get displayPhone {
    final String cleaned = (userPhone ?? '').trim();
    return cleaned.isNotEmpty ? cleaned : 'no number found';
  }

  List<String> get userPermissions =>
      _prefs.getStringList(_userPermissionsKey) ?? const <String>[];

  // --- Asynchronous Writes (saved to disk) ---

  /// Saves all profile fields for the currently logged-in user.
  /// Any null or empty field actively removes its old key to prevent
  /// stale data from a previous account leaking into the new session.
  Future<void> saveUserProfile({
    required String userId,
    required String name,
    String? email,
    String? phone,
    String? campaign,
    String? role,
    String? tenant,
    List<String> permissions = const <String>[],
  }) async {
    await _writeOrRemove(_userIdKey, userId);
    await _writeOrRemove(_userNameKey, name);
    await _writeOrRemove(_userEmailKey, email);
    await _writeOrRemove(_userPhoneKey, phone);
    await _writeOrRemove(_userCampaignKey, campaign);
    await _writeOrRemove(_userRoleKey, role);
    await _writeOrRemove(_userTenantKey, tenant);

    if (permissions.isEmpty) {
      await _prefs.remove(_userPermissionsKey);
    } else {
      await _prefs.setStringList(_userPermissionsKey, permissions);
    }
    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][PREFS] saveUserProfile | userId=$userId, name=$name, hasPhone=${phone != null && phone.trim().isNotEmpty}, campaign=${campaign ?? '<none>'}',
      );
    }
  }

  /// Updates only the active campaign (e.g., when switching campaigns on Home).
  Future<void> saveSelectedCampaign(String? campaignId) async {
    await _writeOrRemove(_userCampaignKey, campaignId);
  }

  /// Wipes all user-specific keys on logout or 401 session expiry,
  /// without erasing general app-wide preferences.
  Future<void> clearUserSessionData() async {
    await _prefs.remove(_userIdKey);
    await _prefs.remove(_userNameKey);
    await _prefs.remove(_userEmailKey);
    await _prefs.remove(_userPhoneKey);
    await _prefs.remove(_userCampaignKey);
    await _prefs.remove(_userRoleKey);
    await _prefs.remove(_userTenantKey);
    await _prefs.remove(_userPermissionsKey);
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][PREFS] clearUserSessionData | wipedAllUserKeys=true');
    }
  }

  /// Private helper: saves a trimmed non-empty string, or removes the key.
  Future<void> _writeOrRemove(String key, String? value) async {
    final String? cleaned = value?.trim();
    if (cleaned == null || cleaned.isEmpty) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, cleaned);
    }
  }
}