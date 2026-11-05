import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/bottomnavbar.dart';
import 'package:puckarena/screens/daily_spin_screen.dart';
import 'package:puckarena/screens/inventory_screen.dart';
import 'package:puckarena/screens/tournament_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:puckarena/services/leaderboard_service.dart';
import 'package:puckarena/services/user_manager.dart';

export 'package:puckarena/services/leaderboard_service.dart'
    show LeaderboardTab, LeaderboardPlayer, LeaderboardService;

class LeaderboardRankedScreen extends StatefulWidget {
  final int userCoins;
  final Uint8List? userProfileImage;

  const LeaderboardRankedScreen({
    super.key,
    this.userCoins = 1500,
    this.userProfileImage,
  });

  @override
  State<LeaderboardRankedScreen> createState() =>
      _LeaderboardRankedScreenState();
}

class _LeaderboardRankedScreenState extends State<LeaderboardRankedScreen> {
  LeaderboardTab selectedTab = LeaderboardTab.ranked;
  bool _isBackPressed = false;

  @override
  void initState() {
    super.initState();

    _syncFirestore();

    CoinManager.coinsNotifier.addListener(_onCoinsChanged);
  }

  @override
  void dispose() {
    CoinManager.coinsNotifier.removeListener(_onCoinsChanged);
    super.dispose();
  }

  void _onCoinsChanged() {
    LeaderboardService.syncUserScore(
      tab: selectedTab,
      coins: CoinManager.coins,
    );
  }

  Future<void> _syncFirestore() async {
    await LeaderboardService.syncUserScore(
      tab: selectedTab,
      coins: CoinManager.coins,
    );
    await LeaderboardService.seedIfEmpty(selectedTab);
  }

  void _onTabSelected(LeaderboardTab tab) {
    if (selectedTab != tab) {
      setState(() => selectedTab = tab);
      LeaderboardService.syncUserScore(tab: tab, coins: CoinManager.coins);
      LeaderboardService.seedIfEmpty(tab);
    }
  }

  @override
  Widget build(BuildContext context) {
    const double frameWidth = 368;
    const double frameHeight = 633;

    return Scaffold(
      bottomNavigationBar: BottomNavBar(
        currentIndex: 3,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const TournamentScreen()),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const DailySpinScreen()),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const InventoryScreen()),
            );
          } else if (index == 3) {
          } else {
            Navigator.maybePop(context);
          }
        },
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF5BA3D9), Color(0xFF3A8F3A)],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(
                    width: frameWidth,
                    height: frameHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        Positioned(
                          top: 50,
                          bottom: 0,
                          left: 0,
                          right: 0,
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
                                    32,
                                    102,
                                    32,
                                    115,
                                  ),
                                  child: StreamBuilder<List<LeaderboardPlayer>>(
                                    stream:
                                        LeaderboardService.getLeaderboardStream(
                                          selectedTab,
                                        ),
                                    initialData:
                                        LeaderboardService.getDefaultPlayers(
                                          selectedTab,
                                        ),
                                    builder: (context, snapshot) {
                                      List<LeaderboardPlayer> players =
                                          LeaderboardService.getDefaultPlayers(
                                            selectedTab,
                                          );

                                      if (snapshot.hasData &&
                                          snapshot.data != null &&
                                          snapshot.data!.isNotEmpty) {
                                        players = snapshot.data!;
                                      } else if (snapshot.hasData &&
                                          snapshot.data != null &&
                                          snapshot.data!.isEmpty) {
                                        LeaderboardService.seedIfEmpty(
                                          selectedTab,
                                        );
                                      }

                                      final int userRank =
                                          LeaderboardService.calculateRank(
                                            CoinManager.coins,
                                            players,
                                            userId: UserManager.uid,
                                          );

                                      return Column(
                                        children: [
                                          _buildTabSwitcher(),
                                          const SizedBox(height: 8),

                                          Expanded(
                                            child: ClipRect(
                                              child: RefreshIndicator(
                                                color: const Color(0xFF7E3E0E),
                                                backgroundColor: const Color(
                                                  0xFFF7E2B5,
                                                ),
                                                onRefresh: () async {
                                                  await _syncFirestore();
                                                },
                                                child: ListView.separated(
                                                  physics:
                                                      const AlwaysScrollableScrollPhysics(
                                                        parent:
                                                            BouncingScrollPhysics(),
                                                      ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 20,
                                                        vertical: 2,
                                                      ),
                                                  itemCount: players.length,
                                                  separatorBuilder: (_, __) =>
                                                      const SizedBox(height: 5),
                                                  itemBuilder:
                                                      (context, index) {
                                                        return _buildPlayerRow(
                                                          players[index],
                                                        );
                                                      },
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 6),

                                          _buildCurrentUserBar(
                                            userRank: userRank,
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Positioned(
                          top: -5,
                          child: SizedBox(
                            width: 388,
                            height: 178,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Image.asset(
                                  'assets/images/goldencrown.png',
                                  width: 388,
                                  height: 178,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/images/privateroom.png',
                                    width: 388,
                                    height: 178,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 20),
                                  child: Text(
                                    'LEADERBOARD',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.lilitaOne(
                                      fontSize: 34,
                                      color: const Color(0xFFFFEB3B),
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w400,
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
                          ),
                        ),

                        Positioned(bottom: 48, child: _buildBackButton()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      height: 38,
      width: 250,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: const Color(0xFF5A3619),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF381F0A), width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _onTabSelected(LeaderboardTab.ranked),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: selectedTab == LeaderboardTab.ranked
                      ? const Color(0xFFFBF4E4)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: selectedTab == LeaderboardTab.ranked
                      ? const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'RANKED',
                  style: GoogleFonts.lilitaOne(
                    fontSize: 14,
                    color: selectedTab == LeaderboardTab.ranked
                        ? const Color(0xFF5B391B)
                        : Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),

          Expanded(
            child: GestureDetector(
              onTap: () => _onTabSelected(LeaderboardTab.league),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: selectedTab == LeaderboardTab.league
                      ? const Color(0xFFFBF4E4)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: selectedTab == LeaderboardTab.league
                      ? const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'LEAGUE',
                  style: GoogleFonts.lilitaOne(
                    fontSize: 14,
                    color: selectedTab == LeaderboardTab.league
                        ? const Color(0xFF5B391B)
                        : Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerRow(LeaderboardPlayer player) {
    final bool isTop3 = player.rank <= 3;
    final String rankText = isTop3 ? '#${player.rank}' : '${player.rank}';
    final bool isCurrent = player.isCurrentUser;

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0x66FFB300) : const Color(0x388B4513),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: isCurrent ? const Color(0xFFFFD54F) : const Color(0x33A66B32),
          width: isCurrent ? 1.4 : 0.8,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              rankText,
              style: GoogleFonts.lilitaOne(
                fontSize: isTop3 ? 17 : 16,
                color: isTop3 ? const Color(0xFFFFF9E6) : Colors.white,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 3,
                    offset: Offset(0, 1.5),
                  ),
                ],
              ),
            ),
          ),

          _buildPlayerAvatar(player),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              player.name + (isCurrent ? ' (YOU)' : ''),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.lilitaOne(
                fontSize: 15,
                color: isCurrent ? const Color(0xFFFFEB3B) : Colors.white,
                letterSpacing: 0.7,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 3,
                    offset: Offset(0, 1.5),
                  ),
                  Shadow(
                    color: Colors.black,
                    blurRadius: 1,
                    offset: Offset(-1, -1),
                  ),
                ],
              ),
            ),
          ),

          _buildCoinPill(player.coins),
        ],
      ),
    );
  }

  Widget _buildPlayerAvatar(LeaderboardPlayer player) {
    Widget imageWidget;
    if (player.avatarBase64 != null && player.avatarBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(player.avatarBase64!);
        imageWidget = Image.memory(bytes, fit: BoxFit.cover);
      } catch (_) {
        imageWidget = Image.asset(
          'assets/images/person.png',
          fit: BoxFit.cover,
        );
      }
    } else if (player.avatar != null && player.avatar!.isNotEmpty) {
      if (player.avatar!.startsWith('http')) {
        imageWidget = Image.network(
          player.avatar!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Image.asset('assets/images/person.png', fit: BoxFit.cover),
        );
      } else {
        imageWidget = Image.asset(
          player.avatar!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.person, color: Colors.white, size: 18),
        );
      }
    } else {
      imageWidget = Image.asset('assets/images/person.png', fit: BoxFit.cover);
    }

    final isCurrent = player.isCurrentUser;

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isCurrent ? const Color(0xFFFFD700) : const Color(0xFF2CB4E8),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: isCurrent
                ? const Color(0x80FFD700)
                : const Color(0x4D2CB4E8),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: ClipOval(child: imageWidget),
    );
  }

  Widget _buildCurrentUserBar({required int userRank}) {
    return Container(
      height: 51,
      width: 418,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(
          0xFFF3D9AF,
        ),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFE2B686), Color(0xFFFBF0DA), Color(0xFFE2B686)],
          stops: [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFC79860), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$userRank',
              style: GoogleFonts.lilitaOne(
                fontSize: 18,
                color: Colors.white,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 3,
                    offset: Offset(0, 1.5),
                  ),
                ],
              ),
            ),
          ),

          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2CB4E8), width: 2.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x662CB4E8),
                  blurRadius: 5,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipOval(
              child: ValueListenableBuilder<Uint8List?>(
                valueListenable: UserManager.profileImageNotifier,
                builder: (context, userImage, _) {
                  final img = userImage ?? widget.userProfileImage;
                  if (img != null) {
                    return Image.memory(img, fit: BoxFit.cover);
                  }
                  return Image.asset(
                    'assets/images/person.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.person, color: Colors.white, size: 20),
                  );
                },
              ),
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: UserManager.usernameNotifier,
              builder: (context, username, _) {
                return Text(
                  username.isNotEmpty ? username : 'YOU',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 17,
                    color: Colors.white,
                    letterSpacing: 1.0,
                    shadows: const [
                      Shadow(
                        color: Colors.black87,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                      Shadow(
                        color: Colors.black,
                        blurRadius: 1,
                        offset: Offset(-1, -1),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          ValueListenableBuilder<int>(
            valueListenable: CoinManager.coinsNotifier,
            builder: (context, currentCoins, _) => _buildCoinPill(currentCoins),
          ),
        ],
      ),
    );
  }

  Widget _buildCoinPill(int amount) {
    return SizedBox(
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          Container(
            height: 24,
            margin: const EdgeInsets.only(left: 13),
            padding: const EdgeInsets.only(left: 14, right: 8),
            decoration: BoxDecoration(
              color: const Color(0x66000000),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
                width: 0.8,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '$amount',
              style: GoogleFonts.lilitaOne(
                fontSize: 13,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Positioned(
            left: 0,
            child: Image.asset(
              'assets/images/coin.png',
              width: 26,
              height: 26,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.monetization_on,
                color: Colors.amber,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isBackPressed = true),
      onTapUp: (_) {
        setState(() => _isBackPressed = false);
        Navigator.maybePop(context);
      },
      onTapCancel: () => setState(() => _isBackPressed = false),
      child: AnimatedScale(
        scale: _isBackPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: 136,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFF4D5E), Color(0xFFE5293E), Color(0xFFBF1124)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF1E0306), width: 2.0),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 6,
                offset: Offset(0, 3.5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            'BACK',
            style: GoogleFonts.lilitaOne(
              fontSize: 17,
              color: Colors.white,
              letterSpacing: 1.2,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 3,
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

typedef LeaderboardScreen = LeaderboardRankedScreen;
