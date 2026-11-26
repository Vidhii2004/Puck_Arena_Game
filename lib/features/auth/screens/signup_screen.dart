import 'package:flutter/material.dart';
import 'package:puckarena/features/auth/screens/login_screen.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginScreen(initialMode: AuthMode.signup);
  }
}
