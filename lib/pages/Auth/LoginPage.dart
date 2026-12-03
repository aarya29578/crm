import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:crm_flutter/styles/color_palette.dart';
import 'package:crm_flutter/pages/Auth/AuthController.dart';
import 'package:get/get.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormBuilderState>();

  late final AuthController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : Get.put(AuthController());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(
        () => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: SingleChildScrollView(
              child: SizedBox(
                height: MediaQuery.of(context).size.height,
                child: FormBuilder(
                  key: _formKey,

                  child: AutofillGroup(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // [AUTH-ISSUE][UX] Contradictory First-Time Greeting: Brand-new users see `"Welcome Back!"` on initial launch.
                        Text(
                          controller.isLogin.value
                              ? "Welcome Back!"
                              : "Create New Account",
                          style: TextStyle(
                            color:
                                ColorConstants.MainPurpleBackground,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          controller.isLogin.value
                              ? "Sign in to continue"
                              : "Get your free account now",
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // [AUTH-ISSUE][HIGH] Missing Field Validators & Trimming: Zero `FormBuilderValidators` attached (so `saveAndValidate()` always returns `true` even on blank fields) and no `valueTransformer` to trim accidental leading/trailing whitespace.
                        if (!controller.isLogin.value)
                          FormBuilderTextField(
                            name: 'name',
                            decoration: InputDecoration(
                              labelText: 'Full Name',
                              hintText: 'Enter Full Name',
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              prefixIcon:
                                  const Icon(Icons.person),
                            ),
                          ),

                        if (!controller.isLogin.value)
                          const SizedBox(height: 20),

                        // [AUTH-ISSUE][HIGH] Missing Field Validators & Trimming: Zero `FormBuilderValidators` attached (so `saveAndValidate()` always returns `true` even on blank fields) and no `valueTransformer` to trim accidental leading/trailing whitespace.
                        if (!controller.isLogin.value)
                          FormBuilderTextField(
                            name: 'tenantName',
                            decoration: InputDecoration(
                              labelText: 'Company Name',
                              hintText: 'Enter Company Name',
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(10),
                              ),
                              prefixIcon:
                                  const Icon(Icons.business),
                            ),
                          ),

                        if (!controller.isLogin.value)
                          const SizedBox(height: 20),

                        // [AUTH-ISSUE][HIGH] Missing Field Validators & Trimming: Zero `FormBuilderValidators` attached (so `saveAndValidate()` always returns `true` even on blank fields) and no `valueTransformer` to trim accidental leading/trailing whitespace.
                        FormBuilderTextField(
                          name: 'email',

                          autofillHints: const [
                            AutofillHints.username,
                            AutofillHints.email,
                          ],

                          keyboardType:
                              TextInputType.emailAddress,

                          textInputAction:
                              TextInputAction.next,

                          decoration: InputDecoration(
                            labelText: 'Email',
                            hintText: 'Enter your email',
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                            prefixIcon:
                                const Icon(Icons.email),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // [AUTH-ISSUE][HIGH] Missing Field Validators & Trimming: Zero `FormBuilderValidators` attached (so `saveAndValidate()` always returns `true` even on blank fields) and no `valueTransformer` to trim accidental leading/trailing whitespace.
                        FormBuilderTextField(
                          name: 'password',

                          autofillHints: const [
                            AutofillHints.password,
                          ],

                          // [AUTH-ISSUE][UX] Inverted Password Visibility State/Icon: `showPass` starts `true` while obscuring text, and shows `Icons.visibility` when hidden instead of `Icons.visibility_off`.
                          obscureText:
                              controller.showPass.value,

                          textInputAction:
                              TextInputAction.done,

                          decoration: InputDecoration(
                            // [AUTH-ISSUE][UX] Inverted Password Visibility State/Icon: `showPass` starts `true` while obscuring text, and shows `Icons.visibility` when hidden instead of `Icons.visibility_off`.
                            suffixIcon:
                                GestureDetector(
                              onTap: () {
                                controller.showPass.value =
                                    !controller
                                        .showPass
                                        .value;
                              },
                              child: Icon(
                                controller.showPass.value
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                            ),

                            labelText: 'Password',
                            hintText:
                                'Enter your password',

                            border:
                                OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                10,
                              ),
                            ),

                            prefixIcon:
                                const Icon(Icons.lock),
                          ),
                        ),

                        const SizedBox(height: 20),

                        SizedBox(
                          width: double.infinity,

                          // [AUTH-ISSUE][HIGH] No Loading State / Double-Tap Vulnerability: No `isLoading` flag or button disable while requests are in flight; rapid taps trigger parallel `POST /auth/signup` or `POST /auth/login` calls.
                          child: ElevatedButton(
                            onPressed: () async {
                              final isValid = _formKey
                                      .currentState
                                      ?.saveAndValidate() ??
                                  false;

                              if (!isValid) {
                                return;
                              }

                              final formData =
                                  _formKey.currentState!.value;

                              // [AUTH-ISSUE][CRITICAL] Unawaited Register & Premature Form Wipe: `controller.register()` is not awaited, so `_formKey.currentState?.reset()` clears all 4 fields immediately before the API responds—even when registration fails.
                              // [AUTH-ISSUE][CRITICAL] Credential Log Risk: Never log raw `formData` (contains plaintext password) without redaction/removal.
                              if (!controller.isLogin.value) {
                                controller.register(
                                  formData,
                                  context,
                                );

                                _formKey.currentState?.reset();

                                return;
                              }

                              final requestData = {
                                ...formData,
                                "isMobile": true,
                              };

                              await controller.login(
                                requestData,
                                context,
                              );
                            },

                            style:
                                ElevatedButton.styleFrom(
                              backgroundColor:
                                  ColorConstants
                                      .MainPurpleBackground,

                              padding:
                                  const EdgeInsets.symmetric(
                                vertical: 15,
                              ),

                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(
                                  10,
                                ),
                              ),
                            ),

                            child: Text(
                              controller.isLogin.value
                                  ? 'Sign In'
                                  : 'Sign Up',

                              style:
                                  const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,

                          children: [
                            Text(
                              controller.isLogin.value
                                  ? "Don't have an account? "
                                  : "Already have an account ?",
                            ),

                            const SizedBox(width: 10),

                            GestureDetector(
                              onTap: () {
                                controller.isLogin.value =
                                    !controller
                                        .isLogin
                                        .value;

                                _formKey.currentState
                                    ?.reset();
                              },

                              child: Text(
                                controller.isLogin.value
                                    ? 'Sign Up'
                                    : "Sign In",

                                style: TextStyle(
                                  color: ColorConstants
                                      .MainPurpleBackground,

                                  decoration:
                                      TextDecoration
                                          .underline,

                                  fontWeight:
                                      FontWeight.bold,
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
        ),
      ),
    );
  }
}