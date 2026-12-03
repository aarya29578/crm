import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted vault for authentication tokens.
///
/// Uses Android Keystore on Android and iOS Keychain on iOS.
/// Replaces plain-text `'token'` storage in SharedPreferences.
class TokenStorage {
  // Private key constants: no other file can misspell these strings.
  static const String _accessTokenKey = 'auth_access_token';
  static const String _refreshTokenKey = 'auth_refresh_token';

  final FlutterSecureStorage _storage;

  // Constructor injection: uses the real FlutterSecureStorage by default,
  // while allowing a fake/mock storage to be passed during unit tests.
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Encrypts and saves the JWT access token to secure hardware storage.
  Future<void> saveAccessToken(String token) async {
    final String cleaned = token.trim();
    if (cleaned.isEmpty) {
      await deleteAccessToken();
      return;
    }
    await _storage.write(key: _accessTokenKey, value: cleaned);
  }

  /// Reads and decrypts the saved JWT access token.
  ///
  /// Returns `null` if no token is saved or if Android Keystore decryption
  /// fails (e.g. after an OS security reset), automatically wiping the
  /// unreadable entry so the app never crashes on startup.
  Future<String?> getAccessToken() async {
    try {
      final String? token = await _storage.read(key: _accessTokenKey);
      if (token == null || token.trim().isEmpty) {
        return null;
      }
      return token;
    } catch (_) {
      // Self-heal corrupted Keystore entries instead of crashing.
      await clearAllTokens();
      return null;
    }
  }

  /// Convenience check for whether a non-empty access token exists in storage.
  Future<bool> hasAccessToken() async {
    final String? token = await getAccessToken();
    return token != null;
  }

  /// Deletes only the access token.
  Future<void> deleteAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
  }

  /// Saves a refresh token (ready for future two-token backend rotation).
  Future<void> saveRefreshToken(String refreshToken) async {
    final String cleaned = refreshToken.trim();
    if (cleaned.isEmpty) {
      await _storage.delete(key: _refreshTokenKey);
      return;
    }
    await _storage.write(key: _refreshTokenKey, value: cleaned);
  }

  /// Reads the saved refresh token, or returns `null` if none exists.
  Future<String?> getRefreshToken() async {
    try {
      final String? token = await _storage.read(key: _refreshTokenKey);
      if (token == null || token.trim().isEmpty) {
        return null;
      }
      return token;
    } catch (_) {
      await clearAllTokens();
      return null;
    }
  }

  /// Wipes all auth tokens from secure storage (called on logout and 401).
  Future<void> clearAllTokens() async {
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } catch (_) {
      // Fallback if individual key deletion fails on a corrupted keystore.
      await _storage.deleteAll();
    }
  }
}