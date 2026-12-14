import 'package:crm_flutter/features/leads_validation/data/models/lead_field_config_model.dart';
import 'package:crm_flutter/features/leads_validation/presentation/validators/lead_field_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const Map<String, dynamic> liveLeadFieldResponse = <String, dynamic>{
    'success': true,
    'count': 1,
    'data': <Map<String, dynamic>>[
      <String, dynamic>{
        'model': 'Lead',
        'fields': <String, dynamic>{
          'first': {
            'label': 'First Name',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'middle': {
            'label': 'Middle Name',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'last': {
            'label': 'Last Name',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'phone': {
            'label': 'Phone Number',
            'enabled': true,
            'required': true,
            'hidden': false,
            'masked': false,
          },
          'email': {
            'label': 'Email',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'age': {
            'label': 'Age',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'gender': {
            'label': 'Gender',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'company_name': {
            'label': 'Company Name',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'designation': {
            'label': 'Designation',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'address': {
            'label': 'Address',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'country': {
            'label': 'Country',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'state': {
            'label': 'State',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'city': {
            'label': 'City',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'pincode': {
            'label': 'Pincode',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'website': {
            'label': 'Website',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'priority': {
            'label': 'Priority',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'lead_stage_id': {
            'label': 'Lead Stage',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
          'remarks': {
            'label': 'Remarks',
            'enabled': true,
            'required': false,
            'hidden': true,
            'masked': false,
          },
          'documents': {
            'label': 'Documents',
            'enabled': true,
            'required': false,
            'hidden': false,
            'masked': false,
          },
        },
      },
    ],
  };

  group('LeadFieldConfig parsing', () {
    test('parses all 19 fields from live GET /Leadfield response', () {
      final config = LeadFieldConfig.fromApiResponse(liveLeadFieldResponse);

      expect(config.rules.length, 19);
      expect(config.rules['phone']?.required, isTrue);
      expect(config.rules['phone']?.label, 'Phone Number');
      expect(config.rules['lead_stage_id']?.required, isFalse);
      expect(config.rules['remarks']?.hidden, isTrue);
      expect(config.labelFor('phone', 'Phone'), 'Phone Number *');
      expect(config.labelFor('email', 'Email'), 'Email');
      expect(
        config.labelFor('lead_stage_id', 'Status', alwaysRequired: true),
        'Lead Stage *',
      );
      expect(
        config.labelFor('campaign', 'Campaign *', alwaysRequired: true),
        'Campaign *',
      );
    });

    test('falls back safely when API response is null, empty, or malformed', () {
      for (final bad in <Map<String, dynamic>?>[
        null,
        <String, dynamic>{},
        <String, dynamic>{'success': true, 'data': <dynamic>[]},
        <String, dynamic>{'success': true, 'data': 'invalid'},
      ]) {
        final config = LeadFieldConfig.fromApiResponse(bad);
        expect(config.isRequired('phone'), isTrue);
        expect(config.isRequired('email'), isFalse);
      }
    });
  });

  group('LeadFieldValidator', () {
    test('campaign and lead_stage_id always require selection when alwaysRequired is true', () {
      final config = LeadFieldConfig.fromApiResponse(liveLeadFieldResponse);

      expect(
        LeadFieldValidator.validateDropdown(
          value: null,
          config: config,
          fieldKey: 'campaign',
          fallbackLabel: 'Campaign',
          alwaysRequired: true,
        ),
        'Please select Campaign',
      );
      expect(
        LeadFieldValidator.validateDropdown(
          value: '   ',
          config: config,
          fieldKey: 'lead_stage_id',
          fallbackLabel: 'Lead Stage',
          alwaysRequired: true,
        ),
        'Please select Lead Stage',
      );
      expect(
        LeadFieldValidator.validateDropdown(
          value: 'camp-123',
          config: config,
          fieldKey: 'campaign',
          fallbackLabel: 'Campaign',
          alwaysRequired: true,
        ),
        isNull,
      );
      expect(
        LeadFieldValidator.validateDropdown(
          value: 'stage-123',
          config: config,
          fieldKey: 'lead_stage_id',
          fallbackLabel: 'Lead Stage',
          alwaysRequired: true,
        ),
        isNull,
      );
    });

    test('dynamic required toggle enforces email and first when required: true', () {
      final optionalConfig = LeadFieldConfig.fromApiResponse(
        liveLeadFieldResponse,
      );
      expect(
        LeadFieldValidator.validateText(
          value: '',
          config: optionalConfig,
          fieldKey: 'first',
          fallbackLabel: 'First Name',
        ),
        isNull,
      );
      expect(
        LeadFieldValidator.validateText(
          value: '',
          config: optionalConfig,
          fieldKey: 'email',
          fallbackLabel: 'Email',
          formatValidator: LeadFieldValidator.emailFormat,
        ),
        isNull,
      );

      final requiredConfig = LeadFieldConfig(
        rules: <String, LeadFieldRule>{
          'first': const LeadFieldRule(
            key: 'first',
            label: 'First Name',
            required: true,
          ),
          'email': const LeadFieldRule(
            key: 'email',
            label: 'Email',
            required: true,
          ),
        },
      );
      expect(
        LeadFieldValidator.validateText(
          value: '  ',
          config: requiredConfig,
          fieldKey: 'first',
          fallbackLabel: 'First Name',
        ),
        'First Name is required',
      );
      expect(
        LeadFieldValidator.validateText(
          value: '',
          config: requiredConfig,
          fieldKey: 'email',
          fallbackLabel: 'Email',
          formatValidator: LeadFieldValidator.emailFormat,
        ),
        'Email is required',
      );
      expect(
        LeadFieldValidator.validateText(
          value: 'user@example.com',
          config: requiredConfig,
          fieldKey: 'email',
          fallbackLabel: 'Email',
          formatValidator: LeadFieldValidator.emailFormat,
        ),
        isNull,
      );
    });

    test('format validators validate phone, email, and integer inputs', () {
      expect(LeadFieldValidator.phoneFormat('9876543210'), isNull);
      expect(LeadFieldValidator.phoneFormat('12345'), isNotNull);
      expect(LeadFieldValidator.phoneFormat('98765abc10'), isNotNull);

      expect(LeadFieldValidator.emailFormat('a@b.co'), isNull);
      expect(LeadFieldValidator.emailFormat('not-an-email'), isNotNull);

      expect(LeadFieldValidator.integerFormat('42', 'Age'), isNull);
      expect(
        LeadFieldValidator.integerFormat('42a', 'Pincode'),
        'Pincode must be a number',
      );
    });
  });
}
