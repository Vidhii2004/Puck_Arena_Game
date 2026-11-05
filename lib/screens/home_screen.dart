import 'package:flutter/services.dart';
import 'package:puckarena/screens/inventory_screen.dart';
import 'package:puckarena/screens/settings_screen.dart';
import 'package:puckarena/screens/profile_screen.dart';
import 'package:puckarena/screens/coin_shop_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:puckarena/services/user_manager.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/screens/bottomnavbar.dart';
import 'package:puckarena/screens/compete_with_ai.dart';
import 'package:puckarena/screens/play_online_1vs1_screen.dart';
import 'package:puckarena/screens/play_online_screen.dart';
import 'package:puckarena/screens/daily_spin_screen.dart';
import 'package:puckarena/screens/tournament_screen.dart';
import 'package:puckarena/screens/leaderboard_ranked_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int currentIndex = 0;
  int get coins => CoinManager.coins;
  set coins(int value) => CoinManager.coins = value;

  @override
  void initState() {
    super.initState();
    profileImage = UserManager.profileImage;
    CoinManager.coinsNotifier.addListener(_onCoinsChanged);
    UserManager.profileImageNotifier.addListener(_onProfileChanged);
  }

  @override
  void dispose() {
    CoinManager.coinsNotifier.removeListener(_onCoinsChanged);
    UserManager.profileImageNotifier.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onCoinsChanged() {
    if (mounted) setState(() {});
  }

  void _onProfileChanged() {
    if (mounted) {
      setState(() {
        profileImage = UserManager.profileImage;
      });
    }
  }

  Uint8List? profileImage;
  final ImagePicker picker = ImagePicker();

  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          profileImage = bytes;
        });
        UserManager.setProfileImage(bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E2230),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Change Profile Picture',
                style: GoogleFonts.lilitaOne(
                  color: Colors.white,
                  fontSize: 20,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x3382D724),
                  child: Icon(Icons.photo_library, color: Color(0xFF82D724)),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x3335A7FF),
                  child: Icon(Icons.camera_alt, color: Color(0xFF35A7FF)),
                ),
                title: const Text(
                  'Take a Photo',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget buildProfileAvatar() {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final updatedCoins = await ProfileScreen.navigate(
          context,
          profileImage: profileImage,
          coins: coins,
        );
        if (updatedCoins != null && mounted) {
          setState(() => coins = updatedCoins);
        }
      },
      child: Stack(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2CB4E8), width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D2CB4E8),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipOval(
              child: profileImage != null
                  ? Image.memory(
                      profileImage!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    )
                  : Image.asset(
                      'assets/images/person.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 28,
                        );
                      },
                    ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Color(0xFF82D724),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCoinBalance() {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final updated = await CoinShopScreen.navigate(
          context,
          coins: coins,
          profileImage: profileImage,
        );
        if (updated != null && mounted) {
          setState(() => coins = updated);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 40,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 18),
              height: 29,
              padding: const EdgeInsets.only(left: 24, right: 8),
              decoration: BoxDecoration(
                color: const Color(0x73000000),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: CoinManager.coinsNotifier,
                    builder: (context, currentCoins, _) {
                      return Text(
                        '$currentCoins',
                        style: GoogleFonts.lilitaOne(
                          color: Colors.white,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFF82D724),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Center(
                      child: Image.asset(
                        'assets/images/plus.png',
                        width: 10,
                        height: 10,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 12,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              child: Image.asset(
                'assets/images/coin.png',
                width: 38,
                height: 40,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.monetization_on,
                    color: Colors.amber,
                    size: 32,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSettingsButton() {
    return GestureDetector(
      onTap: () {
        SettingsScreen.show(context);
      },
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0x73000000),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: Center(
          child: Image.asset(
            'assets/images/setting.png',
            width: 22,
            height: 22,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.settings, color: Colors.white, size: 22);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGameButton({
    required String title,
    required String subtitle,
    required String imagePath,
    required List<Color> gradientColors,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 290,
      height: 70,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerRight,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 265,
              height: 60,
              padding: const EdgeInsets.only(left: 62, right: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: gradientColors,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.55),
                    blurRadius: 6,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lilitaOne(
                      color: Colors.white,
                      fontSize: 18,
                      letterSpacing: 0.8,
                      shadows: const [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 3,
                          offset: Offset(0, 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lilitaOne(
                      color: Colors.white.withOpacity(0.92),
                      fontSize: 11.5,
                      letterSpacing: -0.2,
                      shadows: const [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            left: 0,
            child: IgnorePointer(
              child: SizedBox(
                width: 88,
                height: 64,
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background game board image
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(color: const Color(0xFF2C1E14));
            },
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 95),
              child: Column(

                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        buildProfileAvatar(),
                        buildCoinBalance(),
                        buildSettingsButton(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    height: 190,
                    width: 250,
                    child: Image.asset(
                      'assets/images/phome1.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox.shrink();
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  _buildGameButton(
                    title: '1 VS 1 LOCAL',
                    subtitle: 'Play Multiplayer',
                    imagePath: 'assets/images/playmulti.png',
                    gradientColors: const [
                      Color(0xFF3CE166),
                      Color(0xFF20A03D),
                    ],
                    borderColor: const Color(0xFF134E1E),
                    onTap: () async {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PlayOnline1vs1Screen(),
                        ),
                      );
                    },
                  ),
                  _buildGameButton(
                    title: 'COMPETE WITH AI',
                    subtitle: 'You vs Computers',
                    imagePath: 'assets/images/competai.png',
                    gradientColors: const [
                      Color(0xFF5B7FFF),
                      Color(0xFF3555DC),
                    ],
                    borderColor: const Color(0xFF1B2D85),
                    onTap: () async {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CompeteWithAi(),
                        ),
                      );
                    },
                  ),

                  _buildGameButton(
                    title: 'PLAY ONLINE',
                    subtitle: 'Create rooms and play',
                    imagePath: 'assets/images/playonline.png',
                    gradientColors: const [
                      Color(0xFFFF4864),
                      Color(0xFFD8223E),
                    ],
                    borderColor: const Color(0xFF6F0E1E),
                    onTap: () async {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PlayOnlineScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: currentIndex,
        onTap: (index) async {
          if (index == 1) {
            final updatedCoins = await Navigator.push<int>(
              context,
              MaterialPageRoute(
                builder: (context) => DailySpinScreen(initialCoins: coins),
              ),
            );
            if (mounted) {
              setState(() {
                if (updatedCoins != null) coins = updatedCoins;
                currentIndex = 0;
              });
            }
          } else if (index == 0) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => TournamentScreen(initialCoins: coins)),
            );
            if (mounted) {
              setState(() {
                currentIndex = 0;
              });
            }
          } else if (index == 2) {
            final updatedCoins = await Navigator.push<int>(
              context,
              MaterialPageRoute(
                builder: (context) => InventoryScreen(
                  initialCoins: coins,
                  userProfileImage: profileImage,
                ),
              ),
            );
            if (mounted) {
              setState(() {
                if (updatedCoins != null) coins = updatedCoins;
                currentIndex = 0;
              });
            }
          } else if (index == 3) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => LeaderboardRankedScreen(
                  userCoins: coins,
                  userProfileImage: profileImage,
                ),
              ),
            );
            if (mounted) {
              setState(() {
                currentIndex = 0;
              });
            }
          } else {
            setState(() {
              currentIndex = index;
            });
          }
        },
      ),
    );
  }
}
