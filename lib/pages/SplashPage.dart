import 'package:flutter/material.dart';

import 'package:crm_flutter/styles/color_palette.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: ColorConstants.MainPurpleBackground,
        ),
      ),
    );
  }
}