import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/screens/settings_screen.dart';
import 'package:puckarena/screens/coin_shop_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:puckarena/services/user_manager.dart';

class ProfileScreen extends StatefulWidget {
  final int initialCoins;
  final Uint8List? initialProfileImage;
  final String initialUsername;
  final String userId;

  const ProfileScreen({
    super.key,
    this.initialCoins = 1500,
    this.initialProfileImage,
    this.initialUsername = 'CRAZY_SHOOTER',
    this.userId = '1524583',
  });

  static Future<int?> navigate(
    BuildContext context, {
    Uint8List? profileImage,
    int coins = 1500,
  }) {
    return Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          initialCoins: coins,
          initialProfileImage: profileImage,
        ),
      ),
    );
  }

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late int coins;
  bool _isBackPressed = false;
  final ImagePicker _picker = ImagePicker();

  int totalMatches = 128;
  int gameWins = 80;
  int gameLoses = 48;
  String rank = '#5';
  int winRate = 62;
  int winStreak = 12;

  @override
  void initState() {
    super.initState();
    coins = CoinManager.coins;
  }


  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        await UserManager.setProfileImage(bytes);
        HapticFeedback.lightImpact();
      }
    } catch (_) {}
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF4A250E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.white),
                title: Text(
                  'Choose from Gallery',
                  style: GoogleFonts.lilitaOne(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.white),
                title: Text(
                  'Take a Photo',
                  style: GoogleFonts.lilitaOne(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: UserManager.username);
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFFBE8CA),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF7E3E0E), width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'EDIT USERNAME',
                  style: GoogleFonts.lilitaOne(
                    fontSize: 20,
                    color: const Color(0xFF4A250E),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  maxLength: 16,
                  autofocus: true,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 16,
                    color: const Color(0xFF4A250E),
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFBCA07D)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => Navigator.pop(dialogCtx),
                      child: Text(
                        'CANCEL',
                        style: GoogleFonts.lilitaOne(color: Colors.white),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        final trimmed = controller.text.trim();
                        if (trimmed.isNotEmpty) {
                          // Notifier updates instantly; saving continues async
                          UserManager.setUsername(trimmed);
                          HapticFeedback.mediumImpact();
                        }
                        Navigator.pop(dialogCtx);
                      },
                      child: Text(
                        'SAVE',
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
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;

    final double frameWidth = (screenSize.width * 0.92).clamp(310.0, 360.0);
    final double frameHeight = (screenSize.height * 0.86).clamp(560.0, 700.0);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF1E1510)),
          ),

          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildTopAvatar(),
                      _buildCoinBalance(),
                      _buildSettingsButton(),
                    ],
                  ),
                ),

                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: frameWidth,
                      height: frameHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Positioned(
                            top: 62,
                            left: 0,
                            right: 0,
                            bottom: 12,
                            child: Image.asset(
                              'assets/images/create.png',
                              fit: BoxFit.fill,
                              errorBuilder: (_, __, ___) => Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7E2B5),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: const Color(0xFF7E3E0E),
                                    width: 8,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          Positioned(
                            top: -6,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: _buildHeaderBanner(frameWidth * 0.90),
                            ),
                          ),

                          Positioned(
                            top: 175,
                            left: 55,
                            right: 55,
                            bottom: 130,
                            child: Column(
                              children: [
                                _buildUserInfoCard(),
                                const SizedBox(height: 12),

                                Expanded(child: _buildStatsGrid()),
                              ],
                            ),
                          ),

                          Positioned(
                            bottom: 50,
                            left: 0,
                            right: 0,
                            child: Center(child: _buildBackButton()),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarContent({
    required Uint8List? image,
    required String assetPath,
    required Color iconColor,
    required double iconSize,
  }) {
    final Uint8List? img = image ?? widget.initialProfileImage;
    return ClipOval(
      child: img != null
          ? Image.memory(img, fit: BoxFit.cover, gaplessPlayback: true)
          : Image.asset(
              assetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.person, color: iconColor, size: iconSize),
            ),
    );
  }

  Widget _buildTopAvatar() {
    return GestureDetector(
      onTap: _showImageOptions,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2CB4E8), width: 2.3),
          boxShadow: const [
            BoxShadow(color: Color(0x4D2CB4E8), blurRadius: 6, spreadRadius: 1),
          ],
        ),
        child: ValueListenableBuilder<Uint8List?>(
          valueListenable: UserManager.profileImageNotifier,
          builder: (context, image, _) => _avatarContent(
            image: image,
            assetPath: 'assets/images/player1_avatar.png',
            iconColor: Colors.white,
            iconSize: 26,
          ),
        ),
      ),
    );
  }

  Widget _buildCoinBalance() {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final updated = await CoinShopScreen.navigate(
          context,
          coins: coins,
          profileImage: UserManager.profileImage,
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
              height: 30,
              padding: const EdgeInsets.only(left: 24, right: 10),
              decoration: BoxDecoration(
                color: const Color(0x73000000),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: CoinManager.coinsNotifier,
                    builder: (context, currentCoins, _) {
                      return Text(
                        '$currentCoins',
                        style: GoogleFonts.lilitaOne(
                          color: Colors.white,
                          fontSize: 15,
                          letterSpacing: 0.5,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFF82D724),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 13),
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
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.monetization_on,
                  color: Colors.amber,
                  size: 32,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsButton() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        SettingsScreen.show(context);
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0x73000000),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: const Icon(Icons.settings, color: Colors.white, size: 23),
      ),
    );
  }

  Widget _buildHeaderBanner(double width) {
    return SizedBox(
      width: width,
      height: 165,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: width,
            height: 165,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'PROFILE',
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 31,
                color: const Color(0xFFF1C42B),
                letterSpacing: 1.3,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                  Shadow(
                    color: Color(0xFF5A2A00),
                    blurRadius: 1,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfoCard() {
    return Container(
      width: 254,
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECD5BA), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x15000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _showImageOptions,
            child: Container(
              width: 47,
              height: 47,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE25586), width: 2.3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33E25586),
                    blurRadius: 5,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ValueListenableBuilder<Uint8List?>(
                valueListenable: UserManager.profileImageNotifier,
                builder: (context, image, _) => _avatarContent(
                  image: image,
                  assetPath: 'assets/images/player2_avatar.png',
                  iconColor: const Color(0xFFE25586),
                  iconSize: 28,
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ValueListenableBuilder<String>(
                  valueListenable: UserManager.usernameNotifier,
                  builder: (context, name, _) {
                    final shown = name.isNotEmpty
                        ? name
                        : widget.initialUsername;
                    return Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lilitaOne(
                        fontSize: 16.5,
                        color: const Color(0xFF4A250E),
                        letterSpacing: 0.5,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                ValueListenableBuilder<String>(
                  valueListenable: UserManager.uidNotifier,
                  builder: (context, uid, _) {
                    final shownId = uid.isNotEmpty ? uid : widget.userId;
                    return GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: shownId));
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('User ID copied to clipboard!'),
                            duration: Duration(milliseconds: 1000),
                            backgroundColor: Color(0xFF2E7D32),
                          ),
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'USER ID : $shownId',
                              style: GoogleFonts.lilitaOne(
                                fontSize: 10.5,
                                color: const Color(0xFF8B5A2B),
                                letterSpacing: 0.3,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.copy,
                            size: 11,
                            color: Color(0xFF8B5A2B),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          GestureDetector(
            onTap: _showEditNameDialog,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.edit, size: 18, color: Color(0xFF4A250E)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  iconWidget: _buildGamepadIcon(),
                  label: 'TOTAL MATCH',
                  value: '$totalMatches',
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _buildStatCard(
                  iconWidget: _buildTrophyIcon(),
                  label: 'GAME WINS',
                  value: '$gameWins',
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _buildStatCard(
                  iconWidget: _buildBrokenShieldIcon(),
                  label: 'GAME LOSES',
                  value: '$gameLoses',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  iconWidget: _buildRankShieldIcon(),
                  label: 'RANK',
                  value: rank,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: ValueListenableBuilder<int>(
                  valueListenable: CoinManager.coinsNotifier,
                  builder: (context, currentCoins, _) => _buildStatCard(
                    iconWidget: _buildCoinIcon(),
                    label: 'COINS',
                    value: '$currentCoins',
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _buildStatCard(
                  iconWidget: _buildWinRateIcon(),
                  label: 'WIN RATE',
                  value: '$winRate%',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  iconWidget: _buildFlameIcon(),
                  label: 'WIN STREAK',
                  value: '$winStreak',
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(child: SizedBox()),
              const SizedBox(width: 9),
              const Expanded(child: SizedBox()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required Widget iconWidget,
    required String label,
    required String value,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF3DEBA), width: 1.1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 9.5,
                    color: const Color(0xFF5A2A00),
                    letterSpacing: 0.25,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 14,
                    color: const Color(0xFF261104),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),

        Positioned(
          top: -14,
          child: SizedBox(height: 34, child: Center(child: iconWidget)),
        ),
      ],
    );
  }

  Widget _buildGamepadIcon() {
    return Image.asset(
      'assets/images/stat_total_match.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.sports_esports_rounded,
        color: Color(0xFF1E88E5),
        size: 28,
      ),
    );
  }

  Widget _buildTrophyIcon() {
    return Image.asset(
      'assets/images/stat_game_wins.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.emoji_events_rounded,
        color: Color(0xFFFFB300),
        size: 28,
      ),
    );
  }

  Widget _buildBrokenShieldIcon() {
    return Image.asset(
      'assets/images/stat_game_loses.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.shield, color: Color(0xFFE53935), size: 28),
    );
  }

  Widget _buildRankShieldIcon() {
    return Image.asset(
      'assets/images/stat_rank.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.shield_rounded, color: Color(0xFFCFB53B), size: 28),
    );
  }

  Widget _buildCoinIcon() {
    return Image.asset(
      'assets/images/stat_coins.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.monetization_on, color: Color(0xFFFFB300), size: 28),
    );
  }

  Widget _buildWinRateIcon() {
    return Image.asset(
      'assets/images/stat_win_rate.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.track_changes_rounded,
        color: Color(0xFFE91E63),
        size: 28,
      ),
    );
  }

  Widget _buildFlameIcon() {
    return Image.asset(
      'assets/images/stat_win_streak.png',
      height: 34,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.local_fire_department_rounded,
        color: Color(0xFFFF5722),
        size: 28,
      ),
    );
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isBackPressed = true),
      onTapCancel: () => setState(() => _isBackPressed = false),
      onTap: () {
        setState(() => _isBackPressed = false);
        HapticFeedback.lightImpact();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(CoinManager.coins);
        }
      },
      child: AnimatedScale(
        scale: _isBackPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: 150,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFFF383C),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF1E0306), width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 5,
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            'BACK',
            style: GoogleFonts.lilitaOne(
              fontSize: 18,
              color: Colors.white,
              letterSpacing: 1.2,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 2,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
