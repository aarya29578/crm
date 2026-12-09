/// Client-side form validators for Login and Sign-Up screens.
///
/// Compatible with both standard Flutter `TextFormField` and
/// `FormBuilderTextField` (`String? Function(String?)`).
abstract final class AuthValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Validates Full Name on Sign-Up (required, trimmed, min 2 chars, no max).
  static String? validateName(String? value) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required.';
    }
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    return null;
  }

  /// Validates Company / Tenant Name on Sign-Up (required, trimmed, min 2 chars, no max).
  static String? validateTenantName(String? value) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Company name is required.';
    }
    if (trimmed.length < 2) {
      return 'Company name must be at least 2 characters.';
    }
    return null;
  }

  /// Validates Email on both Login and Sign-Up (required, trimmed, standard format, no max).
  static String? validateEmail(String? value) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email is required.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Validates Password on Login (non-empty only, untrimmed — never blocks legacy accounts).
  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    return null;
  }

  /// Validates Password on Sign-Up (untrimmed, min 8 characters, no max).
  static String? validateSignUpPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    return null;
  }
}