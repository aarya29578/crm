import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/features/auth/presentation/controllers/register_controller.dart';
import 'package:crm_flutter/features/auth/presentation/validators/auth_validators.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_footer_link.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_header.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_submit_button.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_text_field.dart';

/// Clean Architecture Sign-Up screen backed by route-scoped [RegisterController].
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
    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][AUTH-UI] signup_submit_validate | isValid=$isValid, email=${_controller.trimmedEmail}',
      );
    }
    if (!isValid) return;

    final bool success = await _controller.submitRegister();
    if (!mounted) return;

    if (success) {
      if (kDebugMode) {
        debugPrint(
          '[AUTH-TRACE][AUTH-UI] signup_success_return | action=Get.back, resultEmail=${_controller.trimmedEmail}',
        );
      }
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: FormBuilder(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const AuthHeader(
                      title: 'Create New Account',
                      subtitle: 'Get your free account now',
                    ),
                    const SizedBox(height: 20),

                    // Full Name Field
                    Obx(
                      () => AuthTextField(
                        name: 'name',
                        controller: _controller.nameController,
                        label: 'Full Name',
                        hint: 'Enter Full Name',
                        prefixIcon: Icons.person,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.name],
                        validator: AuthValidators.validateName,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Company / Tenant Name Field
                    Obx(
                      () => AuthTextField(
                        name: 'tenantName',
                        controller: _controller.tenantNameController,
                        label: 'Company Name',
                        hint: 'Enter Company Name',
                        prefixIcon: Icons.business,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[
                          AutofillHints.organizationName,
                        ],
                        validator: AuthValidators.validateTenantName,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Email Field
                    Obx(
                      () => AuthTextField(
                        name: 'email',
                        controller: _controller.emailController,
                        label: 'Email',
                        hint: 'Enter your email',
                        prefixIcon: Icons.email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.email],
                        validator: AuthValidators.validateEmail,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Password Field (min 8 characters, no max)
                    Obx(
                      () => AuthTextField(
                        name: 'password',
                        controller: _controller.passwordController,
                        label: 'Password',
                        hint: 'Enter your password',
                        prefixIcon: Icons.lock,
                        obscureText: _controller.isPasswordHidden.value,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[
                          AutofillHints.newPassword,
                        ],
                        validator: AuthValidators.validateSignUpPassword,
                        enabled: !_controller.isLoading.value,
                        onSubmitted: (_) => _handleSignUp(),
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
                    const SizedBox(height: 20),

                    // Submit Button
                    Obx(
                      () => AuthSubmitButton(
                        label: 'Sign Up',
                        isLoading: _controller.isLoading.value,
                        onPressed: _handleSignUp,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Back to Sign In
                    AuthFooterLink(
                      promptText: 'Already have an account?',
                      actionText: 'Sign In',
                      onTap: () => Get.back<void>(),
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