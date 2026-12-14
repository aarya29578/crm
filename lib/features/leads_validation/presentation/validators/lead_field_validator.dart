import 'package:crm_flutter/features/leads_validation/data/models/lead_field_config_model.dart';

/// Stateless validation helpers driven by [LeadFieldConfig] (`GET /Leadfield`).
abstract final class LeadFieldValidator {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Validates a dropdown selection (`String?` ID or option value).
  static String? validateDropdown({
    required String? value,
    required LeadFieldConfig config,
    required String fieldKey,
    required String fallbackLabel,
    bool alwaysRequired = false,
  }) {
    if (!config.isRequired(fieldKey, alwaysRequired: alwaysRequired)) {
      return null;
    }
    if (value == null || value.trim().isEmpty) {
      final String label = config.rawLabelFor(fieldKey, fallbackLabel);
      return 'Please select $label';
    }
    return null;
  }

  /// Validates a text input field, checking requiredness first and optional
  /// [formatValidator] when the trimmed input is non-empty.
  static String? validateText({
    required String? value,
    required LeadFieldConfig config,
    required String fieldKey,
    required String fallbackLabel,
    bool alwaysRequired = false,
    String? Function(String trimmed)? formatValidator,
  }) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      if (config.isRequired(fieldKey, alwaysRequired: alwaysRequired)) {
        final String label = config.rawLabelFor(fieldKey, fallbackLabel);
        return '$label is required';
      }
      return null;
    }

    if (formatValidator != null) {
      return formatValidator(trimmed);
    }
    return null;
  }

  /// Validates a 10-digit phone number (digits only).
  static String? phoneFormat(String trimmed) {
    final String digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length != 10 || int.tryParse(trimmed) == null) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  /// Validates standard email syntax.
  static String? emailFormat(String trimmed) {
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates that [trimmed] parses as an integer (e.g., age, pincode).
  static String? integerFormat(String trimmed, String label) {
    if (int.tryParse(trimmed) == null) {
      return '$label must be a number';
    }
    return null;
  }
}
