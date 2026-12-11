import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:get/get.dart';

import 'package:permission_handler/permission_handler.dart';

import 'package:crm_flutter/local_storage/up_coming_followups_controller.dart';
import 'package:crm_flutter/notifications/notifications_controller.dart';

import 'package:crm_flutter/core/config/app_config.dart';
import 'package:crm_flutter/core/routes/app_routes.dart';
import 'package:crm_flutter/features/auth/presentation/controllers/login_controller.dart';
import 'package:crm_flutter/features/auth/presentation/validators/auth_validators.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_footer_link.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_header.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_submit_button.dart';
import 'package:crm_flutter/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:crm_flutter/widgets/poppups/poppups.dart';

/// Clean Architecture Sign-In screen backed by route-scoped [LoginController].
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GlobalKey<FormBuilderState> _formKey = GlobalKey<FormBuilderState>();
  final LoginController _controller = Get.find<LoginController>();

  @override
  void initState() {
    super.initState();
    final dynamic args = Get.arguments;
    final bool isSessionExpired = args is Map && args['sessionExpired'] == true;
    if (kDebugMode) {
      debugPrint(
        '[AUTH-TRACE][AUTH-UI] login_initState | sessionExpired=$isSessionExpired, snackBarScheduled=$isSessionExpired',
      );
    }
    if (isSessionExpired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your session has expired. Please sign in again.'),
          ),
        );
      });
    }
  }

  Future<void> _handleLogin() async {
    final bool isValid = _formKey.currentState?.saveAndValidate() ?? false;
    if (kDebugMode) {
      debugPrint('[AUTH-TRACE][AUTH-UI] login_submit_validate | isValid=$isValid');
    }
    if (!isValid) return;

    final bool success = await _controller.submitLogin();
    if (!mounted) return;

    if (success) {
      TextInput.finishAutofillContext();
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-UI] post_login_hooks_start | running=true');
      }
      await _runPostLoginHooks();
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-UI] post_login_hooks_end | target=${AppRoutes.home}');
      }
      if (!mounted) return;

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

  Future<void> _runPostLoginHooks() async {
    if (Get.isRegistered<FollowUpController>()) {
      await Get.find<FollowUpController>().init();
    }
    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().startNotificationPolling();
    }
    await <Permission>[Permission.phone, Permission.contacts].request();
  }

  Future<void> _openSignUp() async {
    final dynamic result = await Get.toNamed<dynamic>(AppRoutes.signup);
    if (!mounted) return;

    if (result is String && result.isNotEmpty) {
      if (kDebugMode) {
        debugPrint('[AUTH-TRACE][AUTH-UI] signup_return_prefill | email=$result');
      }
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
            padding: const EdgeInsets.all(20),
            child: FormBuilder(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const AuthHeader(
                      title: 'Welcome!',
                      subtitle: 'Sign in to continue',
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
                        autofillHints: const <String>[
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        validator: AuthValidators.validateEmail,
                        enabled: !_controller.isLoading.value,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Password Field
                    Obx(
                      () => AuthTextField(
                        name: 'password',
                        controller: _controller.passwordController,
                        label: 'Password',
                        hint: 'Enter your password',
                        prefixIcon: Icons.lock,
                        obscureText: _controller.isPasswordHidden.value,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[AutofillHints.password],
                        validator: AuthValidators.validateLoginPassword,
                        enabled: !_controller.isLoading.value,
                        onSubmitted: (_) => _handleLogin(),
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
                        label: 'Sign In',
                        isLoading: _controller.isLoading.value,
                        onPressed: _handleLogin,
                      ),
                    ),

                    // Feature-flagged Sign-Up link (set enableMobileSignUp = false to hide)
                    if (AppConfig.enableMobileSignUp) ...<Widget>[
                      const SizedBox(height: 40),
                      AuthFooterLink(
                        promptText: "Don't have an account?",
                        actionText: 'Sign Up',
                        onTap: _openSignUp,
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
