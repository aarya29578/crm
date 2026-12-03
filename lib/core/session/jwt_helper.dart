import 'dart:convert';

/// Pure-Dart utility for inspecting JWT tokens locally without external packages.
///
/// Remember: This ONLY decodes the payload (Part 2) for client-side checks
/// like startup expiry validation. Real signature verification always happens
/// on the backend server.
class JwtHelper {
  // Private constructor: all methods are static.
  JwtHelper._();

  /// Decodes Part 2 (the payload) of a JWT into a Map.
  /// Returns `null` if the token is empty, malformed, or not valid JSON.
  static Map<String, dynamic>? decodePayload(String token) {
    if (token.trim().isEmpty) {
      return null;
    }

    try {
      // A valid JWT always has 3 parts: Header.Payload.Signature
      final List<String> parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }

      // Part 2 (index 1) is the Base64Url-encoded JSON payload.
      final String payloadPart = parts[1];

      // Restores missing '=' padding required by Dart's base64Url.decode().
      final String normalized = base64Url.normalize(payloadPart);

      // Base64Url String -> Raw Bytes -> UTF-8 JSON String -> Dart Map
      final List<int> bytes = base64Url.decode(normalized);
      final String jsonString = utf8.decode(bytes);
      final dynamic decoded = jsonDecode(jsonString);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (_) {
      // Malformed Base64, invalid UTF-8, or broken JSON -> treat as invalid.
      return null;
    }
  }

  /// Extracts the expiration DateTime (in UTC) from the JWT's `exp` claim.
  /// Returns `null` if the token is invalid or has no `exp` field.
  static DateTime? getExpiryDate(String token) {
    final Map<String, dynamic>? payload = decodePayload(token);
    if (payload == null) {
      return null;
    }

    final dynamic exp = payload['exp'];
    if (exp is! int) {
      return null;
    }

    // JWT `exp` is in Unix seconds; Dart DateTime expects milliseconds.
    return DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true);
  }

//M A I N    R E Q    M E T H ------------------------------------------

  /// Returns `true` if the token is malformed, missing `exp`, or expired.
  ///
  /// Uses a 30-second [buffer] so a token about to die in a few seconds
  /// is treated as expired before firing API requests.
  static bool isExpired(
    String token, {
    Duration buffer = const Duration(seconds: 30),
  }) {
    final DateTime? expiryDate = getExpiryDate(token);
    if (expiryDate == null) {
      return true;
    }

    final DateTime nowUtc = DateTime.now().toUtc();
    final DateTime effectiveExpiry = expiryDate.subtract(buffer);

    return nowUtc.isAfter(effectiveExpiry) ||
        nowUtc.isAtSameMomentAs(effectiveExpiry);
  }
}