import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:get/get.dart';

import 'package:crm_flutter/core/config/app_config.dart';
import 'package:crm_flutter/core/routes/app_routes.dart';
import 'package:crm_flutter/features/auth/presentation/controllers/login_controller.dart';
import 'package:crm_flutter/features/auth/presentation/validators/auth_validators.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_submit_button.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:crm_flutter/styles/color_palette.dart';
import 'package:crm_flutter/widgets/poppups/poppups.dart';

/// Clean Architecture Sign-In screen backed by [LoginController].
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GlobalKey<FormBuilderState> _formKey = GlobalKey<FormBuilderState>();
  final LoginController _controller = Get.find<LoginController>();

  Future<void> _handleLogin() async {
    final bool isValid = _formKey.currentState?.saveAndValidate() ?? false;
    if (!isValid) return;

    final bool success = await _controller.submitLogin();
    if (!mounted) return;

    if (success) {
      TextInput.finishAutofillContext();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User logged in successfully.')),
      );
      Get.offAllNamed<void>(AppRoutes.home);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.errorMessage.value ?? 'Login failed. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _openSignUp() async {
    final dynamic result = await Get.toNamed<dynamic>(AppRoutes.signup);
    if (!mounted) return;

    if (result is String && result.isNotEmpty) {
      _controller.prefillEmail(result);
      successPopup(context, 'User registered successfully.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                      'Sign In',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in to continue to your CRM account',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 32),

                    // Email Field
                    Obx(
                      () => AuthTextField(
                        name: 'email',
                        controller: _controller.emailController,
                        label: 'Email',
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        validator: AuthValidators.validateEmail,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    Obx(
                      () => AuthTextField(
                        name: 'password',
                        controller: _controller.passwordController,
                        label: 'Password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _controller.isPasswordHidden.value,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[AutofillHints.password],
                        validator: AuthValidators.validateLoginPassword,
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
                        label: 'Sign In',
                        isLoading: _controller.isLoading.value,
                        onPressed: _handleLogin,
                      ),
                    ),

                    // Feature-flagged Sign-Up link (hide by setting enableMobileSignUp = false)
                    if (AppConfig.enableMobileSignUp) ...<Widget>[
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Text("Don't have an account? "),
                          TextButton(
                            onPressed: _openSignUp,
                            child: Text(
                              'Sign Up',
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