import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/features/gameplay/screens/one_vs_one_game_screen.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/features/shop/screens/inventory_screen.dart';
import 'package:puckarena/features/tournament/screens/tournament_screen.dart';
import 'package:puckarena/features/leaderboard/screens/leaderboard_ranked_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/core/widgets/bottom_nav_bar.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';

class CompeteWithAi extends StatefulWidget {
  const CompeteWithAi({super.key});

  @override
  State<CompeteWithAi> createState() => _CompeteWithAiState();
}

class _CompeteWithAiState extends State<CompeteWithAi> {
  int currentIndex = -1;
  Uint8List? get profileImage => UserManager.profileImage;

  @override
  void initState() {
    super.initState();
    UserManager.profileImageNotifier.addListener(_onProfileChanged);
  }

  @override
  void dispose() {
    UserManager.profileImageNotifier.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onProfileChanged() {
    if (mounted) setState(() {});
  }

  Future<void> pickImage(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        await UserManager.setProfileImage(bytes);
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
      onTap: showImageOptions,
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
      onTap: () {
        HapticFeedback.lightImpact();
        CoinShopScreen.navigate(
          context,
          coins: CoinManager.coins,
          profileImage: profileImage,
        );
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

  Widget buildBackButton() => const GameCircleBackButton();

  Widget _buildGameButton({
    required String title,
    required String imagePath,
    required String bgImagePath,
    // required Color borderColor,
    required VoidCallback onTap,
    double iconLeft = -15,
    double iconTop = -10,
    double iconWidth = 64,
    double iconHeight = 53,
    double textLeftPadding = 68,
  }) {
    return Container(
      width: 211,
      height: 60,
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background button
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              padding: EdgeInsets.only(left: textLeftPadding, right: 12),
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(bgImagePath),
                  fit: BoxFit.fill,
                ),
                // borderRadius: BorderRadius.circular(12 ),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lilitaOne(
                        color: Colors.white,
                        fontSize: 18,
                        letterSpacing: -0.3,
                        shadows: const [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 3,
                            offset: Offset(0, 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Left icon (overlapping)
          Positioned(
            left: iconLeft,
            top: iconTop,
            child: IgnorePointer(
              child: SizedBox(
                width: iconWidth,
                height: iconHeight,
                child: Image.asset(imagePath, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _startAiMatch(int entryFee, String botName, int round) async {
    if (CoinManager.coins < entryFee) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough coins! Need $entryFee coins.',
            style: GoogleFonts.lilitaOne(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
      return;
    }
    await CoinManager.spendCoins(entryFee);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OneVsOneGameScreen(
          entryFee: entryFee,
          player1Name: UserManager.username,
          player2Name: botName,
          player1Image: profileImage,
          roundNumber: round,
          vsBot: true,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,

      body: Stack(
        fit: StackFit.expand,
        children: [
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            buildBackButton(),
                            const SizedBox(width: 8),
                            buildProfileAvatar(),
                          ],
                        ),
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
                    title: 'BEGINNER',
                    imagePath: 'assets/images/beginner.png',
                    bgImagePath: 'assets/images/green.png',
                    iconLeft: 1,
                    iconTop: -4,
                    iconWidth: 64,
                    iconHeight: 53,
                    textLeftPadding: 66,
                    // borderColor: const Color(0xFF134E1E),
                    onTap: () => _startAiMatch(100, 'AI_BEGINNER', 1),
                  ),

                  _buildGameButton(
                    title: 'INTERMEDIATE',
                    imagePath: 'assets/images/intermediate.png',
                    bgImagePath: 'assets/images/blue.png',
                    iconLeft: -10,
                    iconTop: -15,
                    iconWidth: 75,
                    iconHeight: 70,
                    textLeftPadding: 66,
                    //borderColor: const Color(0xFF1B2D85),
                    onTap: () => _startAiMatch(500, 'AI_INTERMEDIATE', 2),
                  ),

                  _buildGameButton(
                    title: 'ADVANCED',
                    imagePath: 'assets/images/advance.png',
                    bgImagePath: 'assets/images/red.png',
                    iconLeft: -2,
                    iconTop: -10,
                    iconWidth: 59,
                    iconHeight: 55,
                    textLeftPadding: 66,
                    // borderColor: const Color(0xFF6F0E1E),
                    onTap: () => _startAiMatch(1000, 'AI_EXPERT', 3),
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
          setState(() {
            currentIndex = index;
          });
          if (index == 0) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    TournamentScreen(initialCoins: CoinManager.coins),
              ),
            );
          } else if (index == 1) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    DailySpinScreen(initialCoins: CoinManager.coins),
              ),
            );
          } else if (index == 2) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => InventoryScreen(
                  initialCoins: CoinManager.coins,
                  userProfileImage: profileImage,
                ),
              ),
            );
          } else if (index == 3) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => LeaderboardRankedScreen(
                  userCoins: CoinManager.coins,
                  userProfileImage: profileImage,
                ),
              ),
            );
          }
          if (mounted) {
            setState(() {
              currentIndex = -1;
            });
          }
        },
      ),
    );
  }
}
