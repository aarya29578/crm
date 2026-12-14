/// Immutable per-field rule parsed from `GET /api/v1/Leadfield`.
class LeadFieldRule {
  final String key;
  final String label;
  final bool enabled;
  final bool required;
  final bool hidden;
  final bool masked;

  const LeadFieldRule({
    required this.key,
    required this.label,
    this.enabled = true,
    this.required = false,
    this.hidden = false,
    this.masked = false,
  });

  factory LeadFieldRule.fromJson(String key, Map<String, dynamic> json) {
    return LeadFieldRule(
      key: key,
      label: (json['label'] ?? '').toString().trim(),
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      required: json['required'] is bool ? json['required'] as bool : false,
      hidden: json['hidden'] is bool ? json['hidden'] as bool : false,
      masked: json['masked'] is bool ? json['masked'] as bool : false,
    );
  }
}

/// Immutable collection of backend-driven lead field configuration rules.
class LeadFieldConfig {
  final Map<String, LeadFieldRule> rules;

  const LeadFieldConfig({required this.rules});

  /// Safe fallback when `GET /Leadfield` is unavailable, empty, or malformed.
  factory LeadFieldConfig.fallbackDefaults() {
    return const LeadFieldConfig(
      rules: <String, LeadFieldRule>{
        'phone': LeadFieldRule(
          key: 'phone',
          label: 'Phone Number',
          enabled: true,
          required: true,
        ),
      },
    );
  }

  /// Parses the envelope returned by `DioApi.getLeadFields()`.
  ///
  /// Supports both:
  /// - `{"success": true, "data": [{"model": "Lead", "fields": {...}}]}`
  /// - `{"data": {"fields": {...}}}`
  /// - `{"fields": {...}}`
  factory LeadFieldConfig.fromApiResponse(Map<String, dynamic>? response) {
    if (response == null || response.isEmpty) {
      return LeadFieldConfig.fallbackDefaults();
    }

    dynamic rawFields;
    final dynamic data = response['data'];
    if (data is List && data.isNotEmpty) {
      final dynamic first = data.first;
      if (first is Map) {
        rawFields = first['fields'];
      }
    } else if (data is Map) {
      rawFields = data['fields'];
    } else if (response['fields'] is Map) {
      rawFields = response['fields'];
    }

    if (rawFields is! Map || rawFields.isEmpty) {
      return LeadFieldConfig.fallbackDefaults();
    }

    final Map<String, LeadFieldRule> parsed = <String, LeadFieldRule>{};
    rawFields.forEach((dynamic rawKey, dynamic rawValue) {
      final String key = rawKey.toString().trim();
      if (key.isEmpty || rawValue is! Map) return;
      parsed[key] = LeadFieldRule.fromJson(
        key,
        Map<String, dynamic>.from(rawValue),
      );
    });

    if (parsed.isEmpty) {
      return LeadFieldConfig.fallbackDefaults();
    }

    return LeadFieldConfig(rules: Map<String, LeadFieldRule>.unmodifiable(parsed));
  }

  /// Whether [key] must be filled before form submission.
  bool isRequired(String key, {bool alwaysRequired = false}) {
    if (alwaysRequired) return true;
    return rules[key]?.required ?? false;
  }

  /// Resolves the clean display label for [key] without a trailing `*`.
  String rawLabelFor(String key, String fallbackLabel) {
    final String? apiLabel = rules[key]?.label.trim();
    final String base = (apiLabel != null && apiLabel.isNotEmpty)
        ? apiLabel
        : fallbackLabel.trim();
    if (base.endsWith('*')) {
      return base.substring(0, base.length - 1).trimRight();
    }
    return base;
  }

  /// Resolves the display label for [key] and appends `' *'` when required.
  String labelFor(
    String key,
    String fallbackLabel, {
    bool alwaysRequired = false,
  }) {
    final String cleanBase = rawLabelFor(key, fallbackLabel);
    if (isRequired(key, alwaysRequired: alwaysRequired)) {
      return '$cleanBase *';
    }
    return cleanBase;
  }
}
