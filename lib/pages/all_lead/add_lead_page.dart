import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/features/leads_validation/presentation/validators/lead_field_validator.dart';
import 'package:crm_flutter/styles/color_palette.dart';

import 'add_lead_controller.dart';
import 'package:crm_flutter/pages/Allocations/components/campaign_dynamic_fields_widget.dart';

class AddLeadPage extends StatelessWidget {
  AddLeadPage({super.key});

  final AddLeadController controller = Get.put(AddLeadController());

  static const double _gap = 16;

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,

      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: ColorConstants.MainPurpleBackground,
          width: 2,
        ),
      ),
    );
  }

  Widget _textField(
    String label,
    TextEditingController ctrl, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: _inputDecoration(label),
    );
  }

  Widget _dynamicTextField(
    String fieldKey,
    String fallbackLabel,
    TextEditingController ctrl, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool alwaysRequired = false,
    String? Function(String trimmed)? formatValidator,
  }) {
    return Obx(() {
      final config = controller.leadFieldConfig.value;
      return _textField(
        config.labelFor(
          fieldKey,
          fallbackLabel,
          alwaysRequired: alwaysRequired,
        ),
        ctrl,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: (value) => LeadFieldValidator.validateText(
          value: value,
          config: config,
          fieldKey: fieldKey,
          fallbackLabel: fallbackLabel,
          alwaysRequired: alwaysRequired,
          formatValidator: formatValidator,
        ),
      );
    });
  }

  Widget _attachmentSection() {
    return Obx(() {
      final files = controller.selectedFiles;
      final config = controller.leadFieldConfig.value;
      final headerLabel = config.labelFor('documents', 'Attachments');

      return FormField<int>(
        key: ValueKey('attachments-field-${files.length}-${config.isRequired('documents')}'),
        initialValue: files.length,
        validator: (_) {
          if (config.isRequired('documents') && controller.selectedFiles.isEmpty) {
            final cleanLabel = config.rawLabelFor('documents', 'Attachments');
            return '$cleanLabel is required';
          }
          return null;
        },
        builder: (formState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: formState.hasError
                        ? Colors.red.shade700
                        : Colors.grey.shade300,
                  ),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      headerLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Add File Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,

                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await controller.pickDocuments();
                          formState.didChange(controller.selectedFiles.length);
                        },

                        icon: const Icon(Icons.attach_file),

                        label: const Text("Add Attachment"),

                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: ColorConstants.MainPurpleBackground,
                          ),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    // Selected Files
                    if (files.isNotEmpty) ...[
                      const SizedBox(height: 12),

                      const Text(
                        "Selected Files",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),

                      const SizedBox(height: 8),

                      ...List.generate(files.length, (index) {
                        final file = files[index];

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),

                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),

                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                          ),

                          child: Row(
                            children: [
                              const Icon(Icons.insert_drive_file, size: 22),

                              const SizedBox(width: 10),

                              Expanded(
                                child: Text(
                                  file.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),

                              IconButton(
                                onPressed: () {
                                  controller.removeFile(index);
                                  formState.didChange(
                                    controller.selectedFiles.length,
                                  );
                                },

                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              if (formState.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(
                    formState.errorText!,
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ColorConstants.MainPurpleBackground,

        elevation: 0,

        iconTheme: const IconThemeData(color: Colors.white),

        title: const Text(
          "Add New Lead",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
      ),

      body: Form(
        key: controller.formKey,

        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),

          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;

              final bool isMobile = maxWidth < 600;

              final double columnWidth = isMobile
                  ? maxWidth
                  : (maxWidth - _gap) / 2;

              Widget field(Widget child, {double? width}) {
                return SizedBox(width: width ?? columnWidth, child: child);
              }

              Widget full(Widget child) {
                return SizedBox(width: maxWidth, child: child);
              }

              return Wrap(
                spacing: _gap,
                runSpacing: _gap,

                children: [
                  field(
                    _dynamicTextField(
                      'first',
                      'First Name',
                      controller.firstNameController,
                    ),
                  ),

                  field(
                    _dynamicTextField(
                      'middle',
                      'Middle Name',
                      controller.middleNameController,
                    ),
                  ),

                  field(
                    _dynamicTextField(
                      'last',
                      'Last Name',
                      controller.lastNameController,
                    ),
                  ),

                  // SOURCE *
                  field(
                    Obx(
                      () => DropdownButtonFormField<String>(
                        value: controller.source.value,

                        isExpanded: true,

                        decoration: _inputDecoration("Source *"),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Source is required";
                          }

                          return null;
                        },

                        items: controller.sourceList.map((source) {
                          return DropdownMenuItem<String>(
                            value: source.sId,

                            child: Text(source.name ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.source.value = value;
                        },
                      ),
                    ),
                  ),

                  // ASSIGN USER *
                  field(
                    Obx(
                      () => DropdownButtonFormField<String>(
                        value: controller.assignUser.value,

                        isExpanded: true,

                        decoration: _inputDecoration("Assign User *"),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Assign User is required";
                          }

                          return null;
                        },

                        items: controller.assignUserList.map((user) {
                          return DropdownMenuItem<String>(
                            value: user["_id"]?.toString(),

                            child: Text(user["name"]?.toString() ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.assignUser.value = value;
                        },
                      ),
                    ),
                  ),

                  //  CAMPAIGN *
                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      return DropdownButtonFormField<String>(
                        value: controller.campaign.value,

                        isExpanded: true,

                        decoration: _inputDecoration(
                          config.labelFor(
                            'campaign',
                            'Campaign',
                            alwaysRequired: true,
                          ),
                        ),

                        validator: (value) =>
                            LeadFieldValidator.validateDropdown(
                              value: value,
                              config: config,
                              fieldKey: 'campaign',
                              fallbackLabel: 'Campaign',
                              alwaysRequired: true,
                            ),

                        items: controller.campaignList.map((campaign) {
                          return DropdownMenuItem<String>(
                            value: campaign.sId,

                            child: Text(campaign.name ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.campaign.value = value;
                        },
                      );
                    }),
                  ),

                  // RATING
                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      return DropdownButtonFormField<String>(
                        value: controller.rating.value,

                        isExpanded: true,

                        decoration: _inputDecoration(
                          config.labelFor('priority', 'Rating'),
                        ),

                        validator: (value) =>
                            LeadFieldValidator.validateDropdown(
                              value: value,
                              config: config,
                              fieldKey: 'priority',
                              fallbackLabel: 'Rating',
                            ),

                        items: controller.ratingList.map((item) {
                          return DropdownMenuItem<String>(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.rating.value = value;
                        },
                      );
                    }),
                  ),

                  // AGE
                  field(
                    _dynamicTextField(
                      'age',
                      'Age',
                      controller.ageController,
                      keyboardType: TextInputType.number,
                      formatValidator: (v) =>
                          LeadFieldValidator.integerFormat(v, 'Age'),
                    ),
                  ),

                  // GENDER
                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      final genderValue = controller.gender.value;
                      return FormField<String>(
                        key: ValueKey(
                          'gender-field-$genderValue-${config.isRequired('gender')}',
                        ),
                        initialValue: genderValue,
                        validator: (_) {
                          if (config.isRequired('gender') &&
                              controller.gender.value.trim().isEmpty) {
                            final cleanLabel = config.rawLabelFor(
                              'gender',
                              'Gender',
                            );
                            return 'Please select $cleanLabel';
                          }
                          return null;
                        },
                        builder: (formState) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  config.labelFor('gender', 'Gender'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 12,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Radio<String>(
                                          value: "Male",
                                          groupValue: controller.gender.value,
                                          onChanged: (v) {
                                            if (v != null) {
                                              controller.gender.value = v;
                                              formState.didChange(v);
                                            }
                                          },
                                        ),
                                        const Text("Male"),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Radio<String>(
                                          value: "Female",
                                          groupValue: controller.gender.value,
                                          onChanged: (v) {
                                            if (v != null) {
                                              controller.gender.value = v;
                                              formState.didChange(v);
                                            }
                                          },
                                        ),
                                        const Text("Female"),
                                      ],
                                    ),
                                  ],
                                ),
                                if (formState.hasError)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 4,
                                      left: 4,
                                    ),
                                    child: Text(
                                      formState.errorText!,
                                      style: TextStyle(
                                        color: Colors.red.shade700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      );
                    }),
                  ),

                  field(
                    _dynamicTextField(
                      'phone',
                      'Phone Number',
                      controller.phoneController,
                      keyboardType: TextInputType.phone,
                      formatValidator: LeadFieldValidator.phoneFormat,
                    ),
                  ),

                  field(
                    _dynamicTextField(
                      'email',
                      'Email',
                      controller.emailController,
                      keyboardType: TextInputType.emailAddress,
                      formatValidator: LeadFieldValidator.emailFormat,
                    ),
                  ),

                  field(
                    _dynamicTextField(
                      'company_name',
                      'Company Name',
                      controller.companyController,
                    ),
                  ),

                  field(
                    _dynamicTextField(
                      'designation',
                      'Designation',
                      controller.designationController,
                    ),
                  ),

                  full(
                    _dynamicTextField(
                      'address',
                      'Address',
                      controller.addressController,
                      maxLines: 3,
                    ),
                  ),

                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      return DropdownButtonFormField<String>(
                        value: controller.country.value,

                        isExpanded: true,

                        decoration: _inputDecoration(
                          config.labelFor('country', 'Country'),
                        ),

                        validator: (value) =>
                            LeadFieldValidator.validateDropdown(
                              value: value,
                              config: config,
                              fieldKey: 'country',
                              fallbackLabel: 'Country',
                            ),

                        items: controller.countryList.map((country) {
                          return DropdownMenuItem<String>(
                            value: country.sId,

                            child: Text(country.name ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.country.value = value;

                          if (value != null) {
                            controller.loadStates(value);
                          }
                        },
                      );
                    }),
                  ),

                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      return DropdownButtonFormField<String>(
                        value: controller.state.value,

                        isExpanded: true,

                        decoration: _inputDecoration(
                          config.labelFor('state', 'State'),
                        ),

                        validator: (value) =>
                            LeadFieldValidator.validateDropdown(
                              value: value,
                              config: config,
                              fieldKey: 'state',
                              fallbackLabel: 'State',
                            ),

                        items: controller.stateList.map((state) {
                          return DropdownMenuItem<String>(
                            value: state.sId,

                            child: Text(state.name ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.state.value = value;

                          if (value != null) {
                            controller.loadCities(value);
                          }
                        },
                      );
                    }),
                  ),

                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      return DropdownButtonFormField<String>(
                        value: controller.city.value,

                        isExpanded: true,

                        decoration: _inputDecoration(
                          config.labelFor('city', 'City'),
                        ),

                        validator: (value) =>
                            LeadFieldValidator.validateDropdown(
                              value: value,
                              config: config,
                              fieldKey: 'city',
                              fallbackLabel: 'City',
                            ),

                        items: controller.cityList.map((city) {
                          return DropdownMenuItem<String>(
                            value: city.sId,

                            child: Text(city.name ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.city.value = value;
                        },
                      );
                    }),
                  ),

                  field(
                    _dynamicTextField(
                      'pincode',
                      'Pincode',
                      controller.pincodeController,
                      keyboardType: TextInputType.number,
                      formatValidator: (v) =>
                          LeadFieldValidator.integerFormat(v, 'Pincode'),
                    ),
                  ),

                  field(
                    _dynamicTextField(
                      'website',
                      'Website',
                      controller.websiteController,
                    ),
                  ),

                  field(
                    Obx(() {
                      final config = controller.leadFieldConfig.value;
                      return DropdownButtonFormField<String>(
                        value: controller.status.value,

                        isExpanded: true,

                        decoration: _inputDecoration(
                          config.labelFor(
                            'lead_stage_id',
                            'Status',
                            alwaysRequired: true,
                          ),
                        ),

                        validator: (value) =>
                            LeadFieldValidator.validateDropdown(
                              value: value,
                              config: config,
                              fieldKey: 'lead_stage_id',
                              fallbackLabel: 'Status',
                              alwaysRequired: true,
                            ),

                        items: controller.leadStageList.map((stage) {
                          return DropdownMenuItem<String>(
                            value: stage.sId,
                            child: Text(stage.name ?? ""),
                          );
                        }).toList(),

                        onChanged: (value) {
                          controller.status.value = value;

                          // Clear previously selected date/time
                          controller.statusDateTime.value = null;
                        },
                      );
                    }),
                  ),

                  // Date & Time appears only after selecting Status
                  Obx(() {
                    if (controller.status.value == null ||
                        controller.status.value!.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return field(
                      InkWell(
                        onTap: () => controller.selectStatusDateTime(context),
                        child: InputDecorator(
                          decoration: _inputDecoration("Date & Time *"),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 20),
                              const SizedBox(width: 10),

                              Expanded(
                                child: Text(
                                  controller.statusDateTime.value == null
                                      ? "Select date & time"
                                      : "${controller.statusDateTime.value!.day.toString().padLeft(2, '0')}/"
                                            "${controller.statusDateTime.value!.month.toString().padLeft(2, '0')}/"
                                            "${controller.statusDateTime.value!.year} "
                                            "${TimeOfDay.fromDateTime(controller.statusDateTime.value!).format(context)}",
                                  style: TextStyle(
                                    color:
                                        controller.statusDateTime.value == null
                                        ? Colors.grey
                                        : Colors.black,
                                  ),
                                ),
                              ),

                              const Icon(Icons.access_time),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  field(_textField("PNM", controller.pnmController)),

                  full(
                    _dynamicTextField(
                      'remarks',
                      'Remarks',
                      controller.remarksController,
                      maxLines: 4,
                    ),
                  ),

                  Obx(() {
                    final campaignId = controller.campaign.value;
                    if (campaignId == null || campaignId.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return full(
                      CampaignDynamicFieldsWidget(
                        key: controller.dynamicFieldsKey,
                        campaignId: campaignId,
                        decorationBuilder: (label, isRequired) =>
                            _inputDecoration(isRequired ? "$label *" : label),
                      ),
                    );
                  }),

                  full(_attachmentSection()),

                  SizedBox(
                    width: maxWidth,

                    child: isMobile
                        ? Column(
                            children: [
                              // Cancel
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),

                                  side: BorderSide(
                                    color: ColorConstants.MainPurpleBackground,
                                  ),

                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),

                                onPressed: () => Get.back(),

                                child: Text(
                                  "Cancel",
                                  style: TextStyle(
                                    color: ColorConstants.MainPurpleBackground,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Create Lead
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      ColorConstants.MainPurpleBackground,

                                  foregroundColor: Colors.white,

                                  minimumSize: const Size.fromHeight(52),

                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),

                                onPressed: () async {
                                  if (!controller.formKey.currentState!
                                      .validate()) {
                                    Get.snackbar(
                                      "Required Fields",
                                      "Please fill all required fields.",
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: Colors.red,
                                      colorText: Colors.white,
                                    );

                                    return;
                                  }

                                  await controller.createLead();
                                },

                                child: const Text(
                                  "Create Lead",
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              // Cancel
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),

                                    side: BorderSide(
                                      color:
                                          ColorConstants.MainPurpleBackground,
                                    ),

                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),

                                  onPressed: () => Get.back(),

                                  child: Text(
                                    "Cancel",
                                    style: TextStyle(
                                      color:
                                          ColorConstants.MainPurpleBackground,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Create Lead
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        ColorConstants.MainPurpleBackground,

                                    foregroundColor: Colors.white,

                                    minimumSize: const Size.fromHeight(52),

                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),

                                  onPressed: () async {
                                    if (!controller.formKey.currentState!
                                        .validate()) {
                                      Get.snackbar(
                                        "Required Fields",
                                        "Please fill all required fields.",
                                        snackPosition: SnackPosition.BOTTOM,
                                        backgroundColor: Colors.red,
                                        colorText: Colors.white,
                                      );

                                      return;
                                    }

                                    await controller.createLead();
                                  },

                                  child: const Text(
                                    "Create Lead",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
