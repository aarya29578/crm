import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/features/auth/presentation/controllers/register_controller.dart';
import 'package:crm_flutter/features/auth/presentation/validators/auth_validators.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_submit_button.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:crm_flutter/styles/color_palette.dart';

/// Clean Architecture Sign-Up screen backed by [RegisterController].
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final GlobalKey<FormBuilderState> _formKey = GlobalKey<FormBuilderState>();
  final RegisterController _controller = Get.find<RegisterController>();

  Future<void> _handleSignUp() async {
    final bool isValid = _formKey.currentState?.saveAndValidate() ?? false;
    if (!isValid) return;

    final bool success = await _controller.submitRegister();
    if (!mounted) return;

    if (success) {
      // Pop back to LoginPage with the trimmed email so LoginPage pre-fills it
      // and displays the success popup cleanly.
      Get.back<String>(result: _controller.trimmedEmail);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.errorMessage.value ??
                'Registration failed. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: FormBuilder(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'Create New Account',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Fill in your details to get started',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 32),

                    // Full Name
                    Obx(
                      () => AuthTextField(
                        name: 'name',
                        controller: _controller.nameController,
                        label: 'Full Name',
                        prefixIcon: Icons.person_outline,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.name],
                        validator: AuthValidators.validateName,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Company / Tenant Name
                    Obx(
                      () => AuthTextField(
                        name: 'tenantName',
                        controller: _controller.tenantNameController,
                        label: 'Company Name',
                        prefixIcon: Icons.business_outlined,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[
                          AutofillHints.organizationName,
                        ],
                        validator: AuthValidators.validateTenantName,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Email
                    Obx(
                      () => AuthTextField(
                        name: 'email',
                        controller: _controller.emailController,
                        label: 'Email',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.email],
                        validator: AuthValidators.validateEmail,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Password (min 8 chars, no max)
                    Obx(
                      () => AuthTextField(
                        name: 'password',
                        controller: _controller.passwordController,
                        label: 'Password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _controller.isPasswordHidden.value,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[
                          AutofillHints.newPassword,
                        ],
                        validator: AuthValidators.validateSignUpPassword,
                        enabled: !_controller.isLoading.value,
                        suffixIcon: IconButton(
                          onPressed: _controller.togglePasswordVisibility,
                          icon: Icon(
                            _controller.isPasswordHidden.value
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    Obx(
                      () => AuthSubmitButton(
                        label: 'Sign Up',
                        isLoading: _controller.isLoading.value,
                        onPressed: _handleSignUp,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Back to Sign In
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Text('Already have an account? '),
                        TextButton(
                          onPressed: () => Get.back<void>(),
                          child: Text(
                            'Sign In',
                            style: TextStyle(
                              color: ColorConstants.MainPurpleBackground,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}