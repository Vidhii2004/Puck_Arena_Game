import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:puckarena/features/auth/screens/login_screen.dart';
import 'package:puckarena/features/gameplay/screens/gameplay_tutorial_screen.dart';
import 'package:puckarena/features/gameplay/screens/one_vs_one_game_screen.dart';
import 'package:puckarena/features/gameplay/screens/pause_screen.dart';
import 'package:puckarena/features/gameplay/screens/win_loss_screen.dart';
import 'package:puckarena/features/multiplayer/screens/create_room_screen.dart';
import 'package:puckarena/features/profile/screens/profile_screen.dart';
import 'package:puckarena/features/ranked/screens/ranked_game_ready_screen.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/features/shop/screens/inventory_screen.dart';
import 'package:puckarena/firebase_options.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/sound_service.dart';
import 'package:puckarena/core/services/ticket_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';

import 'features/auth/screens/signup_screen.dart';
import 'features/ranked/screens/rank_match_finder_screen.dart';
import 'features/splash/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase init: $e');
  }
  await UserManager.init();
  await CoinManager.loadFromFirestore();
  await TicketManager.loadFromFirestore();
  await SoundService.instance.init();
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
