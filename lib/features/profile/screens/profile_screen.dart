import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/ticket_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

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
  final ImagePicker _picker = ImagePicker();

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

  Future<void> _selectPresetAvatar(String assetPath) async {
    try {
      final ByteData data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List();
      await UserManager.setProfileImage(bytes);
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  void _showImageOptions() {
    const presetAvatars = [
      {'name': 'Avatar 1', 'path': 'assets/images/person.png'},
      {'name': 'Avatar 2', 'path': 'assets/images/player1_avatar.png'},
      {'name': 'Avatar 3', 'path': 'assets/images/player2_avatar.png'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF4A250E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Wrap(
              children: [
                Center(
                  child: Text(
                    'CHOOSE AVATAR',
                    style: GoogleFonts.lilitaOne(
                      color: const Color(0xFFF1C42B),
                      fontSize: 18,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: presetAvatars.map((avatar) {
                      final path = avatar['path']!;
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          _selectPresetAvatar(path);
                        },
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF2CB4E8),
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 6,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(path, fit: BoxFit.cover),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const Divider(color: Colors.white24, thickness: 1),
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
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFBCA07D)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFBCA07D)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: Color(0xFF7E3E0E),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(dialogCtx),
                        child: Container(
                          height: 38,
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage('assets/images/red.png'),
                              fit: BoxFit.fill,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 3,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'CANCEL',
                            style: GoogleFonts.lilitaOne(
                              color: Colors.white,
                              fontSize: 14,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          final trimmed = controller.text.trim();
                          if (trimmed.isNotEmpty) {
                            // Notifier updates instantly; saving continues async
                            UserManager.setUsername(trimmed);
                            HapticFeedback.mediumImpact();
                          }
                          Navigator.pop(dialogCtx);
                        },
                        child: Container(
                          height: 38,
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage('assets/images/green.png'),
                              fit: BoxFit.fill,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 3,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'SAVE',
                            style: GoogleFonts.lilitaOne(
                              color: Colors.white,
                              fontSize: 14,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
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

    final double frameWidth = (screenSize.width * 0.92).clamp(320.0, 360.0);
    final double frameHeight = (screenSize.height * 0.80).clamp(510.0, 560.0);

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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildCoinBalance(),
                          const SizedBox(width: 8),
                          _buildTicketBalance(),
                        ],
                      ),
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
                            top: 36,
                            left: 0,
                            right: 0,
                            bottom: 16,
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

                          Positioned(top: -8, child: _buildHeaderBanner(310)),

                          Positioned(
                            top: 135,
                            left: 52,
                            right: 44,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildUserInfoCard(),
                                const SizedBox(height: 8),
                                _buildStatsGrid(),
                              ],
                            ),
                          ),

                          Positioned(bottom: 42, child: _buildBackButton()),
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
    final Uint8List? img =
        image ?? widget.initialProfileImage ?? UserManager.profileImage;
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
            assetPath: 'assets/images/person.png',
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

  Widget _buildTicketBalance() {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DailySpinScreen()),
        );
        if (mounted) setState(() {});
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
              padding: const EdgeInsets.only(left: 22, right: 8),
              decoration: BoxDecoration(
                color: const Color(0x73000000),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: TicketManager.ticketsNotifier,
                    builder: (context, currentTickets, _) {
                      return Text(
                        '$currentTickets',
                        style: GoogleFonts.lilitaOne(
                          color: const Color(0xFF6EE7B7),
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
                      color: const Color(0xFF10B981),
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
                'assets/images/spinnote.png',
                width: 34,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.confirmation_num,
                  color: Color(0xFF6EE7B7),
                  size: 24,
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
      height: 145,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: width,
            height: 145,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              'PROFILE',
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 32,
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
      height: 56,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8D5B5), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 3,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _showImageOptions,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFB2D0),
                    border: Border.all(
                      color: const Color(0xFF2CB4E8),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: ValueListenableBuilder<Uint8List?>(
                      valueListenable: UserManager.profileImageNotifier,
                      builder: (context, image, _) => _avatarContent(
                        image: image,
                        assetPath: 'assets/images/person.png',
                        iconColor: Colors.white,
                        iconSize: 26,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2CB4E8),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      size: 8,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: ValueListenableBuilder<String>(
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
                              fontSize: 15,
                              color: const Color(0xFF4C270F),
                              letterSpacing: 0.5,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _showEditNameDialog,
                      behavior: HitTestBehavior.opaque,
                      child: const Icon(
                        Icons.edit,
                        size: 14,
                        color: Color(0xFF7E3E0E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                ValueListenableBuilder<String>(
                  valueListenable: UserManager.uidNotifier,
                  builder: (context, uid, _) {
                    final shownId = uid.isNotEmpty ? uid : widget.userId;
                    return Text(
                      'USER ID : $shownId',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 10,
                        color: const Color(0xFF8B5A2B),
                        letterSpacing: 0.4,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ValueListenableBuilder<bool>(
            valueListenable: UserManager.isOnlineNotifier,
            builder: (context, online, _) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: online
                      ? const Color(0x2400E676)
                      : const Color(0x24757575),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: online ? const Color(0xFF00E676) : Colors.grey,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: online ? const Color(0xFF00E676) : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      online ? 'ONLINE' : 'OFFLINE',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 9,
                        color: online
                            ? const Color(0xFF008F38)
                            : Colors.grey.shade700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: UserManager.totalMatchesNotifier,
                builder: (context, matches, _) => _buildStatCard(
                  iconWidget: _buildGamepadIcon(),
                  label: 'TOTAL MATCH',
                  value: '$matches',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: UserManager.gameWinsNotifier,
                builder: (context, wins, _) => _buildStatCard(
                  iconWidget: _buildTrophyIcon(),
                  label: 'GAME WINS',
                  value: '$wins',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: UserManager.gameLosesNotifier,
                builder: (context, loses, _) => _buildStatCard(
                  iconWidget: _buildBrokenShieldIcon(),
                  label: 'GAME LOSES',
                  value: '$loses',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  UserManager.totalMatchesNotifier,
                  UserManager.gameWinsNotifier,
                ]),
                builder: (context, _) => _buildStatCard(
                  iconWidget: _buildWinRateIcon(),
                  label: 'WIN RATE',
                  value: '${UserManager.winRate}%',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: UserManager.winStreakNotifier,
                builder: (context, streak, _) => _buildStatCard(
                  iconWidget: _buildFlameIcon(),
                  label: 'WIN STREAK',
                  value: '$streak',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: UserManager.highestWinStreakNotifier,
                builder: (context, streak, _) => _buildStatCard(
                  iconWidget: _buildBestStreakIcon(),
                  label: 'BEST STREAK',
                  value: '$streak',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: UserManager.rankNotifier,
                builder: (context, rankVal, _) => _buildStatCard(
                  iconWidget: _buildRankShieldIcon(),
                  label: 'RANK',
                  value: rankVal,
                ),
              ),
            ),
            const SizedBox(width: 8),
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
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: TicketManager.ticketsNotifier,
                builder: (context, currentTickets, _) => _buildStatCard(
                  iconWidget: Image.asset(
                    'assets/images/spinnote.png',
                    width: 26,
                    height: 18,
                    fit: BoxFit.contain,
                  ),
                  label: 'TICKETS',
                  value: '$currentTickets',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required Widget iconWidget,
    required String label,
    required String value,
  }) {
    return SizedBox(
      height: 70,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Cream card container at bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: 14,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE8D5B5), width: 0.8),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 3,
                    offset: Offset(0, 1.5),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: GoogleFonts.lilitaOne(
                        fontSize: 9,
                        color: const Color(0xFF5A381E),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: GoogleFonts.lilitaOne(
                        fontSize: 13.5,
                        color: const Color(0xFF331A0A),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Icon sliding to the top by position overlapping the card
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(child: SizedBox(height: 30, child: iconWidget)),
          ),
        ],
      ),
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
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.shield, color: Color(0xFFE53935), size: 28),
    );
  }

  Widget _buildRankShieldIcon() {
    return Image.asset(
      'assets/images/stat_rank.png',
      height: 34,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.shield_rounded, color: Color(0xFFCFB53B), size: 28),
    );
  }

  Widget _buildCoinIcon() {
    return Image.asset(
      'assets/images/stat_coins.png',
      height: 34,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.monetization_on, color: Color(0xFFFFB300), size: 28),
    );
  }

  Widget _buildWinRateIcon() {
    return Image.asset(
      'assets/images/stat_win_rate.png',
      height: 34,
      fit: BoxFit.cover,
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
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.local_fire_department_rounded,
        color: Color(0xFFFF5722),
        size: 28,
      ),
    );
  }

  Widget _buildBestStreakIcon() {
    return SizedBox(
      height: 32,
      width: 32,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/stat_win_streak.png',
            height: 32,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.local_fire_department_rounded,
              color: Color(0xFFFF5722),
              size: 26,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(1.5),
              decoration: const BoxDecoration(
                color: Color(0xFFF1C42B),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 2)],
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 11,
                color: Color(0xFF4A250E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    return GameBackButton(
      onTap: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(CoinManager.coins);
        }
      },
    );
  }
}
