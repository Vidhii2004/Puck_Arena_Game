import 'package:flutter/material.dart';
import 'package:puckarena/features/auth/screens/login_screen.dart';

class ForgotPasswordScreen extends StatelessWidget {
  final String? initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      initialMode: AuthMode.forgotPassword,
      initialIdentifier: initialEmail,
    );
  }
}
