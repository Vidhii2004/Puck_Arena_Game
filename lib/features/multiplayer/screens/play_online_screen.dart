import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/features/shop/screens/inventory_screen.dart';
import 'package:puckarena/features/tournament/screens/tournament_screen.dart';
import 'package:puckarena/features/leaderboard/screens/leaderboard_ranked_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/core/widgets/bottom_nav_bar.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';
import 'package:puckarena/features/multiplayer/screens/create_join_screen.dart';

class PlayOnlineScreen extends StatefulWidget {
  const PlayOnlineScreen({super.key});

  @override
  State<PlayOnlineScreen> createState() => _PlayOnlineScreenState();
}

class _PlayOnlineScreenState extends State<PlayOnlineScreen> {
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
      onTap: () => SettingsScreen.show(context),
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
    String? subtitle,
    String? imagePath,
    required String bgImagePath,
    // required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 268,
      height: 50,
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background button
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: 68,
              padding: EdgeInsets.only(
                left: imagePath != null ? 72 : 20,
                right: 20,
              ),
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(bgImagePath),
                  fit: BoxFit.fill,
                ),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: imagePath != null ? Alignment.centerLeft : Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: imagePath != null
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lilitaOne(
                      color: Colors.white,
                      fontSize: 18,
                      letterSpacing: 0.5,
                      shadows: const [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 3,
                          offset: Offset(0, 1.5),
                        ),
                      ],
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lilitaOne(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 12,
                        letterSpacing: -0.3,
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
                ],
              ),
            ),
          ),

          // Left icon (overlapping)
          if (imagePath != null)
            Positioned(
              left: -12,
              top: -6,
              child: IgnorePointer(
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: Image.asset(
                    imagePath,
                    fit: BoxFit.contain,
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
                    title: 'SINGLE MATCH',
                    bgImagePath: 'assets/images/green.png',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const CreateJoinScreen(initialRounds: 1),
                        ),
                      );
                    },
                  ),

                  _buildGameButton(
                    title: '3 MATCH SERIES',
                    bgImagePath: 'assets/images/blue.png',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const CreateJoinScreen(initialRounds: 3),
                        ),
                      );
                    },
                  ),

                  _buildGameButton(
                    title: '5 MATCH SERIES',
                    bgImagePath: 'assets/images/red.png',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const CreateJoinScreen(initialRounds: 5),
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
          setState(() {
            currentIndex = index;
          });
          if (index == 0) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TournamentScreen(
                  initialCoins: CoinManager.coins,
                ),
              ),
            );
          } else if (index == 1) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DailySpinScreen(
                  initialCoins: CoinManager.coins,
                ),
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
