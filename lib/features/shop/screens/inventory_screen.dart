import 'dart:typed_data';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/profile/screens/profile_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/ticket_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/features/home/screens/home_screen.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

enum InventoryTab { pucks, boards }

class InventoryItem {
  final String id;
  final String name;
  final String assetPath;
  final int price;

  const InventoryItem({
    required this.id,
    required this.name,
    required this.assetPath,
    required this.price,
  });
}

class InventoryScreen extends StatefulWidget {
  final int initialCoins;
  final Uint8List? userProfileImage;

  const InventoryScreen({
    super.key,
    this.initialCoins = 1500,
    this.userProfileImage,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const double _cardW = 125;
  static const double _cardH = 137;
  static const double _gridSpacing = 10;
  static const Color _cardBrown = Color(0xFFC7AA87);
  static const Color _cardBorder = Color(0xFFBCA07D);
  static const Color _cardWell = Color(0xFFFFF4E5);
  static const Color _gold = Color(0xFFFFD54F);
  static const Color _green = Color(0xFF34C759);
  static const Color _red = Color(0xFFFF383C);

  InventoryTab selectedTab = InventoryTab.pucks;
  String equippedPuckId = 'timber_1';
  String equippedBoardId = 'board_timber';
  late int coins;
  bool _isLoadingInventory = true;
  final ScrollController _scrollController = ScrollController();

  final Set<String> _unlockedIds = {'timber_1', 'board_timber'};

  final List<InventoryItem> pucks = const [
    InventoryItem(
      id: 'timber_1',
      name: 'TIMBER',
      assetPath: 'assets/images/puck_timber.png',
      price: 500,
    ),
    InventoryItem(
      id: 'neon_1',
      name: 'NEON PULSE',
      assetPath: 'assets/images/puck_neon.png',
      price: 1000,
    ),
    InventoryItem(
      id: 'timber_2',
      name: 'TIMBER',
      assetPath: 'assets/images/puck_timber.png',
      price: 500,
    ),
    InventoryItem(
      id: 'neon_2',
      name: 'NEON PULSE',
      assetPath: 'assets/images/puck_neon.png',
      price: 1000,
    ),
    InventoryItem(
      id: 'timber_3',
      name: 'TIMBER',
      assetPath: 'assets/images/puck_timber.png',
      price: 500,
    ),
    InventoryItem(
      id: 'neon_3',
      name: 'NEON PULSE',
      assetPath: 'assets/images/puck_neon.png',
      price: 1000,
    ),
    InventoryItem(
      id: 'timber_4',
      name: 'TIMBER',
      assetPath: 'assets/images/puck_timber.png',
      price: 500,
    ),
    InventoryItem(
      id: 'neon_4',
      name: 'NEON PULSE',
      assetPath: 'assets/images/puck_neon.png',
      price: 1000,
    ),
  ];

  final List<InventoryItem> boards = const [
    InventoryItem(
      id: 'board_timber',
      name: 'ROYAL WALNUT',
      assetPath: 'assets/images/b1.png',
      price: 500,
    ),
    InventoryItem(
      id: 'board_neon',
      name: 'ROYAL RED',
      assetPath: 'assets/images/b2.png',
      price: 1000,
    ),
    InventoryItem(
      id: 'board_timber_2',
      name: 'ARCTIC SURF',
      assetPath: 'assets/images/b3.png',
      price: 500,
    ),
    InventoryItem(
      id: 'board_neon_2',
      name: 'DELUXE',
      assetPath: 'assets/images/b4.png',
      price: 1000,
    ),
    InventoryItem(
      id: 'board_timber_3',
      name: 'FOREST GREEN',
      assetPath: 'assets/images/b5.png',
      price: 500,
    ),
    InventoryItem(
      id: 'board_neon_3',
      name: 'RED RICHNESS',
      assetPath: 'assets/images/b6.png',
      price: 1000,
    ),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    coins = CoinManager.coins;
    _loadInventoryFromFirestore();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInventoryFromFirestore() async {
    if (Firebase.apps.isEmpty) {
      if (mounted) setState(() => _isLoadingInventory = false);
      return;
    }
    try {
      final uid = UserManager.uid;
      if (uid.isEmpty) {
        if (mounted) setState(() => _isLoadingInventory = false);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data() ?? {};

        final rawPucks = data['unlockedPucks'];
        if (rawPucks is List) {
          _unlockedIds.addAll(rawPucks.whereType<String>());
        }

        final rawBoards = data['unlockedBoards'];
        if (rawBoards is List) {
          _unlockedIds.addAll(rawBoards.whereType<String>());
        }

        final savedPuck = data['equippedPuck'] as String?;
        if (savedPuck != null &&
            pucks.any((p) => p.id == savedPuck) &&
            _unlockedIds.contains(savedPuck)) {
          equippedPuckId = savedPuck;
        }

        final savedBoard = data['equippedBoard'] as String?;
        if (savedBoard != null &&
            boards.any((b) => b.id == savedBoard) &&
            _unlockedIds.contains(savedBoard)) {
          equippedBoardId = savedBoard;
        }

        debugPrint(
          ' [Inventory] Loaded — unlocked: $_unlockedIds | '
          'puck: $equippedPuckId | board: $equippedBoardId',
        );
      }
    } catch (e) {
      debugPrint(' [Inventory] loadFromFirestore error (offline?): $e');
    } finally {
      if (mounted) setState(() => _isLoadingInventory = false);
    }
  }

  Future<void> _syncInventoryToFirestore() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final uid = UserManager.uid;
      if (uid.isEmpty) return;

      final unlockedPucks = _unlockedIds
          .where((id) => !id.startsWith('board_'))
          .toList();
      final unlockedBoards = _unlockedIds
          .where((id) => id.startsWith('board_'))
          .toList();

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'unlockedPucks': unlockedPucks,
        'unlockedBoards': unlockedBoards,
        'equippedPuck': equippedPuckId,
        'equippedBoard': equippedBoardId,
      }, SetOptions(merge: true));

      debugPrint(
        '[Inventory] Synced — pucks: $unlockedPucks | '
        'boards: $unlockedBoards | equipped: $equippedPuckId / $equippedBoardId',
      );
    } catch (e) {
      debugPrint(' [Inventory] _syncToFirestore error (offline?): $e');
    }
  }

  void _showMessage(String text, Color color, int ms) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        duration: Duration(milliseconds: ms),
        backgroundColor: color,
      ),
    );
  }

  void _equip(InventoryItem item, bool isPuck) {
    if (isPuck) {
      equippedPuckId = item.id;
    } else {
      equippedBoardId = item.id;
    }
  }

  Future<void> _onItemTapped(InventoryItem item, bool isPuck) async {
    if (_unlockedIds.contains(item.id)) {
      setState(() => _equip(item, isPuck));
      HapticFeedback.lightImpact();
      _showMessage('${item.name} Equipped!', _green, 1000);
      _syncInventoryToFirestore(); // persist new equipped selection
      return;
    }

    _showPurchaseDialog(item, isPuck);
  }

  Future<void> _showPurchaseDialog(InventoryItem item, bool isPuck) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          elevation: 0,
          child: _buildPurchaseDialogContent(dialogContext, item, isPuck),
        );
      },
    );

    if (confirmed == true && mounted) {
      if (CoinManager.coins >= item.price) {
        await CoinManager.spendCoins(item.price);
        setState(() {
          coins = CoinManager.coins;
          _unlockedIds.add(item.id);
          _equip(item, isPuck);
        });
        HapticFeedback.mediumImpact();
        _showMessage('${item.name} Unlocked & Equipped!', _green, 1200);
        _syncInventoryToFirestore();
      } else {
        HapticFeedback.heavyImpact();
        _showMessage('Not enough coins!', _red, 1000);
      }
    }
  }

  Widget _buildPurchaseDialogContent(
    BuildContext dialogContext,
    InventoryItem item,
    bool isPuck,
  ) {
    return Center(
      child: SizedBox(
        width: 310,
        height: 410,
        child: Stack(
          clipBehavior: Clip.none,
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
                      width: 8,
                    ),
                  ),
                ),
              ),
            ),

            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  24,
                  85,
                  24,
                  22,
                ), // reduced padding
                child: Center(
                  child: SingleChildScrollView(
                    // prevents overflow on small screens
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ARE YOU SURE YOU WANT TO\nPURCHASE “${item.name.toUpperCase()}”?',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.jersey25(
                            fontSize: 20,
                            color: const Color(0xFF4A250E),
                            letterSpacing: 0.5,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 16),

                        Container(
                          width: 172,
                          height: 130,
                          decoration: BoxDecoration(
                            color: _cardWell,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(10),
                          child: Image.asset(
                            item.assetPath,
                            width: isPuck ? 84 : 106,
                            height: isPuck ? 84 : 84,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              isPuck ? Icons.circle : Icons.table_restaurant,
                              color: Colors.brown,
                              size: 50,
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
                                Navigator.of(dialogContext).pop(false);
                              },
                            ),
                            const SizedBox(width: 14),
                            _DialogActionButton(
                              label: 'CONFIRM',
                              color: _green,
                              borderColor: const Color(0xFF0F3918),
                              onTap: () {
                                Navigator.of(dialogContext).pop(true);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(InventoryTab tab) {
    if (selectedTab == tab) return;
    setState(() => selectedTab = tab);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;

    final double frameWidth = (screenSize.width * 0.95).clamp(320.0, 350.0);

    final double gridWidth = (frameWidth * 0.70).clamp(
      0.0,
      _cardW * 2 + _gridSpacing,
    );

    final bool isPucks = selectedTab == InventoryTab.pucks;

    return Scaffold(
      extendBody: false,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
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
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final double maxH = constraints.maxHeight;
                        final double frameHeight = (maxH - 12.0).clamp(
                          480.0,
                          680.0,
                        );

                        return SizedBox(
                          width: frameWidth,
                          height: frameHeight,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              Positioned.fill(
                                top: 28,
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
                                top: 136,
                                bottom: 84,
                                left: 0,
                                right: 0,
                                child: _isLoadingInventory
                                    ? const Center(
                                        child: CircularProgressIndicator(
                                          color: Color(0xFFFFD54F),
                                          strokeWidth: 3,
                                        ),
                                      )
                                    : _buildScrollArea(
                                        items: isPucks ? pucks : boards,
                                        isPuck: isPucks,
                                        sidePadding:
                                            (frameWidth - gridWidth) / 2,
                                      ),
                              ),

                              Positioned(
                                top: 0,
                                child: _buildHeaderBanner(frameWidth * 0.90),
                              ),

                              Positioned(bottom: 24, child: _buildBackButton()),
                            ],
                          ),
                        );
                      },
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

  Widget _buildBackButton() {
    return GameBackButton(
      onTap: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(CoinManager.coins);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      },
    );
  }

  Widget _buildHeaderBanner(double width) {
    return SizedBox(
      width: 300,
      height: 143,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: 300,
            height: 143,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'INVENTORY',
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 34,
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

  Widget _buildProfileAvatar() {
    return GestureDetector(
      onTap: () {
        ProfileScreen.navigate(
          context,
          profileImage: UserManager.profileImage ?? widget.userProfileImage,
          coins: coins,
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
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final updated = await CoinShopScreen.navigate(
          context,
          coins: coins,
          profileImage: widget.userProfileImage,
        );
        if (updated != null && mounted) {
          setState(() => coins = updated);
        }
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
              padding: const EdgeInsets.only(left: 22, right: 6),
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
                        style: GoogleFonts.jersey25(
                          color: Colors.white,
                          fontSize: 18,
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
              padding: const EdgeInsets.only(left: 22, right: 6),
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
                        style: GoogleFonts.jersey25(
                          color: const Color(0xFF6EE7B7),
                          fontSize: 18,
                          letterSpacing: 0.5,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(8),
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

  Widget _buildTabSwitcher() {
    return Container(
      width: 220,
      height: 34,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: const Color(0xFF4A250E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF261104), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 3,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildTab('PUCKS', InventoryTab.pucks),
          _buildTab('BOARDS', InventoryTab.boards),
        ],
      ),
    );
  }

  Widget _buildTab(String label, InventoryTab tab) {
    final bool selected = selectedTab == tab;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectTab(tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFBE8CA) : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.jersey25(
              fontSize: 16,
              color: selected
                  ? const Color(0xFF4A250E)
                  : const Color(0xFFFBE8CA),
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScrollArea({
    required List<InventoryItem> items,
    required bool isPuck,
    required double sidePadding,
  }) {
    return ClipRect(
      child: ScrollConfiguration(
        behavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
          scrollbars: false,
        ),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 0, bottom: 12),
                child: Center(child: _buildTabSwitcher()),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(sidePadding, 4, sidePadding, 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: _gridSpacing,
                  mainAxisSpacing: _gridSpacing,
                  childAspectRatio: _cardW / _cardH,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildCard(items[index], isPuck),
                  childCount: items.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(InventoryItem item, bool isPuck) {
    final bool isEquipped = isPuck
        ? equippedPuckId == item.id
        : equippedBoardId == item.id;
    final bool isUnlocked = _unlockedIds.contains(item.id);

    return GestureDetector(
      onTap: () => _onItemTapped(item, isPuck),
      child: Container(
        decoration: BoxDecoration(
          color: _cardBrown,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isEquipped ? _gold : _cardBorder,
            width: isEquipped ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isEquipped
                  ? const Color(0x66FFD54F)
                  : const Color(0x1F000000),
              blurRadius: isEquipped ? 4 : 2,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Column(
            children: [
              // Name strip
              SizedBox(
                height: 24,
                width: double.infinity,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.name,
                        maxLines: 1,
                        style: GoogleFonts.jersey25(
                          fontSize: 14,
                          color: Colors.white,
                          letterSpacing: 0.6,
                          shadows: const [
                            Shadow(
                              color: Colors.black26,
                              blurRadius: 1,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: Container(
                  width: double.infinity,
                  color: _cardWell,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(
                    item.assetPath,
                    width: isPuck ? 64 : 88,
                    height: isPuck ? 64 : 64,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      isPuck ? Icons.circle : Icons.table_restaurant,
                      color: Colors.brown,
                      size: 40,
                    ),
                  ),
                ),
              ),

              SizedBox(
                height: 24,
                width: double.infinity,
                child: Center(
                  child: _buildStatus(item, isEquipped, isUnlocked),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatus(InventoryItem item, bool isEquipped, bool isUnlocked) {
    if (isEquipped) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: _gold, size: 12),
          const SizedBox(width: 4),
          Text(
            'EQUIPPED',
            style: GoogleFonts.jersey25(
              fontSize: 13,
              color: Colors.white,
              letterSpacing: 0.4,
            ),
          ),
        ],
      );
    }
    if (isUnlocked) {
      return Text(
        'EQUIP',
        style: GoogleFonts.jersey25(
          fontSize: 14,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/coin.png',
          width: 13,
          height: 13,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.monetization_on, color: Colors.amber, size: 12),
        ),
        const SizedBox(width: 4),
        Text(
          '${item.price}',
          style: GoogleFonts.jersey25(
            fontSize: 14,
            color: Colors.white,
            letterSpacing: 0.4,
          ),
        ),
      ],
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
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapCancel: () => setState(() => _isPressed = false),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: 111,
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
                color: Colors.black38,
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: GoogleFonts.jersey25(
              fontSize: 18,
              color: Colors.white,
              letterSpacing: 0.8,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 2,
                  offset: Offset(0, 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
