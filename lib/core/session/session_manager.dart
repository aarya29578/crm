import 'package:crm_flutter/core/session/jwt_helper.dart';
import 'package:crm_flutter/core/storage/token_storage.dart';
import 'package:crm_flutter/core/storage/user_prefs_storage.dart';

/// Callback invoked after session storage is wiped (manual logout or 401).
///
/// Registered from `main.dart` so `SessionManager` stays decoupled from
/// GetX controllers, background timers, and UI navigation (`LoginPage`).
typedef SessionClearedCallback = Future<void> Function({
  required bool isExpired,
});

/// Single source of truth for the user's authentication session lifecycle.
///
/// Coordinates encrypted [TokenStorage], non-sensitive [UserPrefsStorage],
/// and local [JwtHelper] validation—with a concurrency lock to prevent
/// multiple simultaneous 401 responses from triggering duplicate logouts.
class SessionManager {
  final TokenStorage _tokenStorage;
  final UserPrefsStorage _userPrefsStorage;

  SessionClearedCallback? _onSessionCleared;

  /// Holds an in-flight cleanup task so concurrent 401s share one execution.
  Future<void>? _activeClearFuture;

  SessionManager({
    required TokenStorage tokenStorage,
    required UserPrefsStorage userPrefsStorage,
    SessionClearedCallback? onSessionCleared,
  })  : _tokenStorage = tokenStorage,
        _userPrefsStorage = userPrefsStorage,
        _onSessionCleared = onSessionCleared;

  /// Registers or updates the app-level teardown & redirect handler.
  void setOnSessionCleared(SessionClearedCallback? callback) {
    _onSessionCleared = callback;
  }

  /// Exposes non-sensitive profile storage for read/campaign updates.
  UserPrefsStorage get userPrefs => _userPrefsStorage;

  /// Reads the current JWT access token from encrypted storage.
  Future<String?> getAccessToken() => _tokenStorage.getAccessToken();

  /// Reads the current refresh token (ready for future two-token rotation).
  Future<String?> getRefreshToken() => _tokenStorage.getRefreshToken();

  /// Checks whether a non-empty, non-expired JWT session exists on disk.
  ///
  /// If a token exists but is expired or malformed, silently wipes the stale
  /// session data so the user is routed cleanly to Login without 401 flashes.
  Future<bool> hasValidSession() async {
    final String? token = await _tokenStorage.getAccessToken();
    if (token == null) {
      return false;
    }

    final bool expired = JwtHelper.isExpired(token);
    if (expired) {
      await clearSession(isExpired: true, notify: false);
      return false;
    }

    return true;
  }

  /// Persists tokens (encrypted) and user profile (SharedPreferences) on login.
  Future<void> startSession({
    required String accessToken,
    String? refreshToken,
    required String userId,
    required String name,
    String? email,
    String? phone,
    String? campaign,
    String? role,
    String? tenant,
    List<String> permissions = const <String>[],
  }) async {
    final List<Future<void>> tasks = <Future<void>>[
      _tokenStorage.saveAccessToken(accessToken),
      _userPrefsStorage.saveUserProfile(
        userId: userId,
        name: name,
        email: email,
        phone: phone,
        campaign: campaign,
        role: role,
        tenant: tenant,
        permissions: permissions,
      ),
    ];

    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      tasks.add(_tokenStorage.saveRefreshToken(refreshToken));
    }

    await Future.wait<void>(tasks);
  }

  /// Unified teardown for both manual logout and 401 forced expiry.
  ///
  /// Protected by [_activeClearFuture]: if multiple 401 responses arrive
  /// simultaneously, only one storage wipe and one UI redirect will execute.
  Future<void> clearSession({
    bool isExpired = false,
    bool notify = true,
  }) {
    final Future<void>? inFlight = _activeClearFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final Future<void> task = _performClearSession(
      isExpired: isExpired,
      notify: notify,
    );
    _activeClearFuture = task;
    return task;
  }

  Future<void> _performClearSession({
    required bool isExpired,
    required bool notify,
  }) async {
    try {
      await Future.wait<void>(<Future<void>>[
        _tokenStorage.clearAllTokens(),
        _userPrefsStorage.clearUserSessionData(),
      ]);

      final SessionClearedCallback? callback = _onSessionCleared;
      if (notify && callback != null) {
        await callback(isExpired: isExpired);
      }
    } finally {
      _activeClearFuture = null;
    }
  }
}