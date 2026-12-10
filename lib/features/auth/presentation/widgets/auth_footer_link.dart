import 'package:flutter/material.dart';

import 'package:crm_flutter/styles/color_palette.dart';

/// Bottom navigation prompt used to switch between Login and Sign-Up screens.
class AuthFooterLink extends StatelessWidget {
  final String promptText;
  final String actionText;
  final VoidCallback onTap;

  const AuthFooterLink({
    super.key,
    required this.promptText,
    required this.actionText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(promptText),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          child: Text(
            actionText,
            style: TextStyle(
              color: ColorConstants.MainPurpleBackground,
              decoration: TextDecoration.underline,
              decorationColor: ColorConstants.MainPurpleBackground,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}