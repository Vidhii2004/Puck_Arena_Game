import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/profile/screens/profile_screen.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/ticket_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

class CoinShopItem {
  final String id;
  final String title;
  final int coins;
  final String priceString;
  final String assetPath;

  const CoinShopItem({
    required this.id,
    required this.title,
    required this.coins,
    required this.priceString,
    required this.assetPath,
  });
}

class CoinShopScreen extends StatefulWidget {
  final int initialCoins;
  final Uint8List? userProfileImage;

  const CoinShopScreen({
    super.key,
    this.initialCoins = 1500,
    this.userProfileImage,
  });

  static Future<int?> navigate(
    BuildContext context, {
    int coins = 1500,
    Uint8List? profileImage,
  }) {
    return Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) =>
            CoinShopScreen(initialCoins: coins, userProfileImage: profileImage),
      ),
    );
  }

  @override
  State<CoinShopScreen> createState() => _CoinShopScreenState();
}

class _CoinShopScreenState extends State<CoinShopScreen> {
  static const Color _red = Color(0xFFEF4444);
  static const Color _green = Color(0xFF22C55E);

  late int coins;

  final List<CoinShopItem> packages = const [
    CoinShopItem(
      id: 'sack_500',
      title: 'POUCH OF COINS',
      coins: 500,
      priceString: '\$500',
      assetPath: 'assets/images/shop_coin_sack.png',
    ),
    CoinShopItem(
      id: 'shell_1000',
      title: 'PEARL SHELL',
      coins: 1000,
      priceString: '\$1000',
      assetPath: 'assets/images/shop_coin_shell.png',
    ),
    CoinShopItem(
      id: 'chest_1500',
      title: 'TREASURE CHEST',
      coins: 500,
      priceString: '\$1500',
      assetPath: 'assets/images/shop_coin_chest.png',
    ),
    CoinShopItem(
      id: 'jar_2000',
      title: 'MAGIC JAR',
      coins: 1000,
      priceString: '\$2000',
      assetPath: 'assets/images/shop_coin_jar.png',
    ),
  ];

  @override
  void initState() {
    super.initState();
    coins = CoinManager.coins;
  }

  void _showMessage(String text, Color color, int ms) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          text,
          style: GoogleFonts.lilitaOne(color: Colors.white, fontSize: 15),
        ),
        duration: Duration(milliseconds: ms),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onItemTapped(CoinShopItem item) async {
    HapticFeedback.lightImpact();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        elevation: 0,
        child: _buildPurchaseDialogContent(dialogCtx, item),
      ),
    );

    if (confirmed == true && mounted) {
      await CoinManager.addCoins(item.coins);
      setState(() {
        coins = CoinManager.coins;
      });
      HapticFeedback.mediumImpact();
      _showMessage('+${item.coins} Coins Added!', _green, 1500);
    }
  }

  Widget _buildPurchaseDialogContent(
    BuildContext dialogCtx,
    CoinShopItem item,
  ) {
    return Center(
      child: SizedBox(
        width: 320,
        height: 380,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/create.png',
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7E2B5),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFF7E3E0E),
                      width: 6,
                    ),
                  ),
                ),
              ),
            ),

            // Inner Content
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(30, 85, 30, 15),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ARE YOU SURE YOU WANT TO\nPURCHASE "${item.coins} COINS"?',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.lilitaOne(
                          fontSize: 15,
                          color: const Color(0xFF4A250E),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        width: 140,
                        height: 110,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4E5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFEAD2B4),
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1A000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            item.assetPath,
                            width: 76,
                            height: 73,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 60),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _DialogActionButton(
                            label: 'CANCEL',
                            color: _red,
                            borderColor: const Color(0xFF1E0306),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.of(dialogCtx).pop(false);
                            },
                          ),
                          const SizedBox(width: 14),
                          _DialogActionButton(
                            label: 'CONFIRM',
                            color: _green,
                            borderColor: const Color(0xFF0F3918),
                            onTap: () {
                              Navigator.of(dialogCtx).pop(true);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;

    final double frameWidth = (screenSize.width * 0.95).clamp(320.0, 350.0);
    final double frameHeight = (screenSize.height * 0.98).clamp(300.0, 600.0);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildProfileAvatar(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildCoinBalance(),
                          const SizedBox(width: 8),
                          _buildTicketBalance(),
                        ],
                      ),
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
                          // Parchment Frame
                          Positioned.fill(
                            top: 70,
                            bottom: 20,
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
                            top: 155,
                            bottom: 110,
                            left: 52,
                            right: 44,
                            child: Center(child: _buildCardsGrid()),
                          ),

                          // Header Banner: COIN SHOP
                          Positioned(
                            top: 0,
                            child: _buildHeaderBanner(frameWidth * 0.90),
                          ),

                          // Back Button
                          Positioned(bottom: 45, child: _buildBackButton()),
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

  Widget _buildProfileAvatar() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        ProfileScreen.navigate(
          context,
          coins: coins,
          profileImage: UserManager.profileImage ?? widget.userProfileImage,
        );
      },
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2CB4E8), width: 2.2),
          boxShadow: const [
            BoxShadow(color: Color(0x4D2CB4E8), blurRadius: 6, spreadRadius: 1),
          ],
        ),
        child: ClipOval(
          child: ValueListenableBuilder<Uint8List?>(
            valueListenable: UserManager.profileImageNotifier,
            builder: (context, userImg, _) {
              final img =
                  userImg ??
                  UserManager.profileImage ??
                  widget.userProfileImage;
              return img != null
                  ? Image.memory(img, width: 42, height: 42, fit: BoxFit.cover)
                  : Image.asset(
                      'assets/images/person.png',
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 26,
                      ),
                    );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCoinBalance() {
    return SizedBox(
      height: 38,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 18),
            height: 28,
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
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    color: const Color(0xFF82D724),
                    borderRadius: BorderRadius.circular(8.5),
                  ),
                  child: const Center(
                    child: Icon(Icons.add, color: Colors.white, size: 12),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            child: Image.asset(
              'assets/images/coin.png',
              width: 36,
              height: 38,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.monetization_on,
                color: Colors.amber,
                size: 30,
              ),
            ),
          ),
        ],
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
        height: 38,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 18),
              height: 28,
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
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(8.5),
                    ),
                    child: Center(
                      child: Image.asset(
                        'assets/images/plus.png',
                        width: 9,
                        height: 9,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 10,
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
                'assets/images/spinnote.png',
                width: 32,
                height: 26,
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

  Widget _buildHeaderBanner(double width) {
    return SizedBox(
      width: 330,
      height: 182,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: 330,
            height: 182,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              'COIN SHOP',
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 30,
                color: const Color(0xFFF1C42B),
                letterSpacing: 1.2,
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

  Widget _buildCardsGrid() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: _buildShopCard(packages[0])),
            const SizedBox(width: 14),
            Expanded(child: _buildShopCard(packages[1])),
          ],
        ),
        const SizedBox(height: 14),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: _buildShopCard(packages[2])),
            const SizedBox(width: 14),
            Expanded(child: _buildShopCard(packages[3])),
          ],
        ),
      ],
    );
  }

  Widget _buildShopCard(CoinShopItem item) {
    return _ShopCardButton(item: item, onTap: () => _onItemTapped(item));
  }

  Widget _buildBackButton() {
    return GameBackButton(
      onTap: () {
        Navigator.of(context).pop(coins);
      },
    );
  }
}

class _ShopCardButton extends StatefulWidget {
  final CoinShopItem item;
  final VoidCallback onTap;

  const _ShopCardButton({required this.item, required this.onTap});

  @override
  State<_ShopCardButton> createState() => _ShopCardButtonState();
}

class _ShopCardButtonState extends State<_ShopCardButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapCancel: () => setState(() => _isPressed = false),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Container(
          height: 136,
          width: 125,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6EB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEAD2B4), width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                height: 28,
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFCCA985),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(10.5),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.item.priceString,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 15.5,
                    color: Colors.white,
                    letterSpacing: 0.6,
                    shadows: const [
                      Shadow(
                        color: Colors.black38,
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: Center(
                  child: Image.asset(
                    widget.item.assetPath,
                    height: 60,
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/coin.png',
                      width: 19,
                      height: 19,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${widget.item.coins}',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 14.5,
                        color: const Color(0xFF4A250E),
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogActionButton extends StatefulWidget {
  final String label;
  final Color color;
  final Color borderColor;
  final VoidCallback onTap;

  const _DialogActionButton({
    required this.label,
    required this.color,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_DialogActionButton> createState() => _DialogActionButtonState();
}

class _DialogActionButtonState extends State<_DialogActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 70),
        child: Container(
          width: 110,
          height: 47,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(
                widget.label == 'CANCEL'
                    ? 'assets/images/red.png'
                    : 'assets/images/green.png',
              ),
              fit: BoxFit.fill,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 3,
                offset: Offset(0, 1.5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: GoogleFonts.lilitaOne(
              color: Colors.white,
              fontSize: 14,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }
}
