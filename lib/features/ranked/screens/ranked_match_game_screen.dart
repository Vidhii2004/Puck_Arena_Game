import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/core/widgets/bottom_nav_bar.dart';
import 'package:puckarena/features/ranked/screens/rank_match_finder_screen.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/features/shop/screens/inventory_screen.dart';
import 'package:puckarena/features/tournament/screens/tournament_screen.dart';
import 'package:puckarena/features/leaderboard/screens/leaderboard_ranked_screen.dart';

typedef RankedMatchGame = RankedMatchGameScreen;

class RankedMatchGameScreen extends StatefulWidget {
  final int initialCoins;

  const RankedMatchGameScreen({super.key, this.initialCoins = 1500});

  @override
  State<RankedMatchGameScreen> createState() => _RankedMatchGameScreenState();
}

class _RankedMatchGameScreenState extends State<RankedMatchGameScreen>
    with SingleTickerProviderStateMixin {
  int currentIndex = -1;
  late int coins;
  Uint8List? profileImage;
  final ImagePicker picker = ImagePicker();

  int online100 = 243;
  int online500 = 143;
  int online1000 = 43;

  Timer? _liveCountTimer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  int? _pressedCardIndex;

  @override
  void initState() {
    super.initState();
    coins = CoinManager.coins;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    final random = Random();
    _liveCountTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        final realCount = UserManager.onlineCount;
        setState(() {
          online100 = realCount > 1
              ? realCount
              : (240 + random.nextInt(9)).clamp(230, 260);
          online500 = realCount > 1
              ? (realCount ~/ 2).clamp(1, 1000)
              : (140 + random.nextInt(7)).clamp(130, 160);
          online1000 = realCount > 1
              ? (realCount ~/ 4).clamp(1, 1000)
              : (40 + random.nextInt(6)).clamp(35, 55);
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _liveCountTimer?.cancel();
    super.dispose();
  }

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
        clipBehavior: Clip.none,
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
    return SizedBox(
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
                GestureDetector(
                  onTap: _showGetCoinsDialog,
                  child: Container(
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
    );
  }

  Widget buildSettingsButton() {
    return GestureDetector(
      onTap: _showSettingsDialog,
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

  void _showGetCoinsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2230),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFC107), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.6),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/images/coin.png', width: 50, height: 50),
                const SizedBox(height: 12),
                Text(
                  'COIN VAULT',
                  style: GoogleFonts.lilitaOne(
                    color: const Color(0xFFFFD54F),
                    fontSize: 22,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Claim 500 Free Coins to keep playing!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lilitaOne(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () {
                    CoinManager.addCoins(500).ignore();
                    setState(() {
                      coins = CoinManager.coins;
                    });
                    Navigator.pop(context);
                  },
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3CE166), Color(0xFF20A03D)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF134E1E),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'CLAIM +500 COINS',
                      style: GoogleFonts.lilitaOne(
                        color: Colors.white,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSettingsDialog() {
    SettingsScreen.show(context);
  }

  void _legacySettingsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2230),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF2CB4E8), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SETTINGS',
                  style: GoogleFonts.lilitaOne(
                    color: Colors.white,
                    fontSize: 22,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 18),
                _buildSettingRow('Sound Effects', true),
                const SizedBox(height: 12),
                _buildSettingRow('Music', true),
                const SizedBox(height: 12),
                _buildSettingRow('Vibration', false),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    height: 42,
                    width: 120,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF5B7FFF), Color(0xFF3555DC)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'CLOSE',
                      style: GoogleFonts.lilitaOne(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingRow(String title, bool initialValue) {
    bool value = initialValue;
    return StatefulBuilder(
      builder: (context, setLocalState) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.lilitaOne(
                color: Colors.white,
                fontSize: 15,
                letterSpacing: 0.5,
              ),
            ),
            Switch(
              value: value,
              activeColor: const Color(0xFF82D724),
              onChanged: (v) {
                setLocalState(() {
                  value = v;
                });
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _onSelectRankedTier({required int fee}) async {
    if (coins < fee) {
      showDialog(
        context: context,
        builder: (context) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2230),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.redAccent, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'INSUFFICIENT COINS',
                    style: GoogleFonts.lilitaOne(
                      color: Colors.white,
                      fontSize: 20,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You need $fee coins to join this Ranked match. Your current balance is $coins coins.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lilitaOne(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.lilitaOne(color: Colors.white60),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF82D724),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _showGetCoinsDialog();
                        },
                        child: Text(
                          'GET COINS',
                          style: GoogleFonts.lilitaOne(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
      return;
    }

    await CoinManager.spendCoins(fee);
    setState(() {
      coins = CoinManager.coins;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RankMatchFinderScreen(
          entryFee: fee,
          feeAlreadyDeducted: true,
          title: 'RANKED GAME',
        ),
      ),
    );
  }

  Widget _buildRankedCard({
    required int index,
    required int fee,
    required int playersOnline,
    required String assetImage,
    required VoidCallback onTap,
  }) {
    final bool isPressed = _pressedCardIndex == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressedCardIndex = index),
        onTapUp: (_) {
          setState(() => _pressedCardIndex = null);
          onTap();
        },
        onTapCancel: () => setState(() => _pressedCardIndex = null),
        child: AnimatedScale(
          scale: isPressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.55),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 2.74,
                    child: Image.asset(
                      assetImage,
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: const Color(0xFF0F172A),
                          alignment: Alignment.center,
                          child: Text(
                            'RANKED FEE $fee',
                            style: GoogleFonts.lilitaOne(color: Colors.white),
                          ),
                        );
                      },
                    ),
                  ),

                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Container(
                        height: 38,
                        width: 140,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 36, bottom: 6),
                        child: FadeTransition(
                          opacity: _pulseAnimation,
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF00FF66),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFF00FF66),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
              return Container(color: const Color(0xFF0F203B));
            },
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 90),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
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

                  const SizedBox(height: 4),

                  SizedBox(
                    height: 185,
                    width: 260,
                    child: Image.asset(
                      'assets/images/phome1.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Text(
                            'PUCK ARENA',
                            style: GoogleFonts.lilitaOne(
                              color: Colors.white,
                              fontSize: 28,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 10),

                  _buildRankedCard(
                    index: 0,
                    fee: 100,
                    playersOnline: online100,
                    assetImage: 'assets/images/ranked_card_green_hd.png',
                    onTap: () => _onSelectRankedTier(fee: 100),
                  ),

                  _buildRankedCard(
                    index: 1,
                    fee: 500,
                    playersOnline: online500,
                    assetImage: 'assets/images/ranked_card_blue_hd.png',
                    onTap: () => _onSelectRankedTier(fee: 500),
                  ),

                  _buildRankedCard(
                    index: 2,
                    fee: 1000,
                    playersOnline: online1000,
                    assetImage: 'assets/images/ranked_card_red_hd.png',
                    onTap: () => _onSelectRankedTier(fee: 1000),
                  ),

                  const SizedBox(height: 16),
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
