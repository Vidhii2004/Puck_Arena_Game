import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:puckarena/firebase_options.dart';
import 'package:puckarena/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Puck Arena',
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}
