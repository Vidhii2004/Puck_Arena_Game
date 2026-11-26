import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/home/screens/home_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/services/lan_multiplayer_service.dart';
import 'package:puckarena/features/ranked/screens/rank_match_finder_screen.dart';
import 'package:puckarena/features/ranked/screens/ranked_game_ready_screen.dart';

typedef WinScreen = WinLossScreen;
typedef LoseScreen = WinLossScreen;
typedef LooseScreen = WinLossScreen;

class WinLossScreen extends StatefulWidget {
  final bool isWin;
  final int entryFee;
  final int roundNumber;
  final int totalRounds;
  final String player1Name;
  final String player2Name;
  final Uint8List? player1Image;
  final String? roomCode;
  final bool vsBot;
  final bool? isHost;
  final String? player1DeviceName;
  final String? player2DeviceName;

  const WinLossScreen({
    super.key,
    this.isWin = true,
    this.entryFee = 100,
    this.roundNumber = 1,
    this.totalRounds = 1,
    this.player1Name = 'DRY_CRAYONS',
    this.player2Name = 'CRAZY_SHOOTER',
    this.player1Image,
    this.roomCode,
    this.vsBot = false,
    this.isHost,
    this.player1DeviceName,
    this.player2DeviceName,
  });

  @override
  State<WinLossScreen> createState() => _WinLossScreenState();
}

class _WinLossScreenState extends State<WinLossScreen>
    with SingleTickerProviderStateMixin {
  late bool _won;
  bool _hasRecordedStats = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  bool get _isOnline => widget.roomCode != null && widget.roomCode!.isNotEmpty;

  int get rewardCoins => widget.entryFee > 0 ? (widget.entryFee * 2) : 150;

  @override
  void initState() {
    super.initState();
    _won = widget.isWin;
    if (!_hasRecordedStats) {
      _hasRecordedStats = true;
      UserManager.recordMatchResult(isWin: _won).ignore();
    }
    if (_won) {
      CoinManager.addCoins(rewardCoins)
          .ignore(); // async fire-and-forget — syncs to Firestore in background
    }
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHomePressed() {
    LanMultiplayerService.instance.stopAll();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  bool get _isMultiplayer =>
      !widget.vsBot &&
      (_isOnline ||
          LanMultiplayerService.instance.isLanConnected ||
          (widget.player2DeviceName != null &&
              widget.player2DeviceName!.isNotEmpty));

  void _onPlayAgainPressed() async {
    // Eliminated loser in multiplayer cannot move to the next round
    if (!_won && _isMultiplayer) {
      _onHomePressed();
      return;
    }

    // 1. Fee deduction if applicable
    if (widget.entryFee > 0) {
      if (CoinManager.coins < widget.entryFee) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Not enough coins to play again! Need ${widget.entryFee} coins.',
                style: GoogleFonts.lilitaOne(color: Colors.white),
              ),
              backgroundColor: const Color(0xFFC62828),
            ),
          );
        }
        return;
      }
      await CoinManager.spendCoins(widget.entryFee);
    }

    if (!mounted) return;

    // 2. Winner advances to next round (Round 1 -> 2 -> 3 -> 4 -> 1).
    // Loser (in vsBot) retries the current round.
    final int nextRound = _won
        ? (widget.roundNumber < 4 ? widget.roundNumber + 1 : 1)
        : widget.roundNumber;

    // Disconnect from the eliminated opponent before moving the winner to the next round
    if (_isMultiplayer) {
      await LanMultiplayerService.instance.stopAll();
      if (!mounted) return;
    }

    _navigateToNextRound(nextRound);
  }

  void _navigateToNextRound(int targetRound) {
    if (!widget.vsBot && _isMultiplayer) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RankMatchFinderScreen(
            entryFee: widget.entryFee,
            feeAlreadyDeducted: true,
            roundNumber: targetRound,
            totalRounds: 4,
          ),
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RankedGameReadyScreen(
          roomCode: widget.roomCode ?? LanMultiplayerService.instance.currentRoomCode,
          entryFee: widget.entryFee,
          player1Name: widget.player1Name,
          player2Name: widget.player2Name,
          player1Image: widget.player1Image,
          player1DeviceName: widget.player1DeviceName,
          player2DeviceName: widget.player2DeviceName,
          isRealDevice: false,
          roundNumber: targetRound,
          totalRounds: 4,
          title: 'RANKED GAME',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cardWidth = (size.width * 0.88).clamp(310.0, 360.0);
    final cardHeight = cardWidth * 1.18;

    final String p1 = widget.player1Name.trim().isNotEmpty
        ? widget.player1Name.trim()
        : (widget.player1DeviceName != null && widget.player1DeviceName!.isNotEmpty
            ? widget.player1DeviceName!
            : (UserManager.username.isNotEmpty ? UserManager.username : 'PLAYER 1'));
    String p2 = widget.player2Name.trim().isNotEmpty
        ? widget.player2Name.trim()
        : (widget.player2DeviceName != null && widget.player2DeviceName!.isNotEmpty
            ? widget.player2DeviceName!
            : 'PLAYER 2');
    if (p2.toUpperCase() == p1.toUpperCase() || p2.isEmpty) {
      if (widget.player2DeviceName != null && widget.player2DeviceName!.isNotEmpty) {
        p2 = widget.player2DeviceName!;
      }
    }

    final topName = p1;
    final topCoins = _won ? rewardCoins : 0;
    final topWinner = _won;
    final topAvatar = widget.player1Image;

    final bottomName = p2;
    final bottomCoins = _won ? 0 : rewardCoins;
    final bottomWinner = !_won;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1E36),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF0F1E36)),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
            child: Container(color: Colors.black.withOpacity(0.35)),
          ),

          SafeArea(
            child: Stack(
              children: [
                Center(
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: cardHeight * 0.12,
                        bottom: 28,
                      ),
                      child: SizedBox(
                        width: cardWidth,
                        height: cardHeight,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: Image.asset(
                                'assets/images/create.png',
                                fit: BoxFit.fill,
                              ),
                            ),

                            // Round & Player Cards inside the parchment
                            Positioned(
                              left: cardWidth * 0.13,
                              right: cardWidth * 0.12,
                              top: cardHeight * 0.23,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // ROUND BADGE
                                  _buildRoundBadge(),
                                  const SizedBox(height: 12),

                                  // TOP PLAYER ROW
                                  _buildPlayerRow(
                                    name: topName,
                                    coins: topCoins,
                                    isWinner: topWinner,
                                    avatar: topAvatar,
                                    isPlayer1: true,
                                    isTopRow: true,
                                  ),
                                  const SizedBox(height: 8),

                                  // BOTTOM PLAYER ROW
                                  _buildPlayerRow(
                                    name: bottomName,
                                    coins: bottomCoins,
                                    isWinner: bottomWinner,
                                    avatar: null,
                                    isPlayer1: false,
                                    isTopRow: false,
                                  ),
                                ],
                              ),
                            ),

                            // TOP HEADER BANNER ("YOU WIN!" or "YOU LOSE!")
                            Positioned(
                              left: -cardWidth * 0.04,
                              right: -cardWidth * 0.04,
                              top: _won
                                  ? -cardHeight * 0.22
                                  : -cardHeight * 0.18,
                              height: _won
                                  ? cardWidth * 0.55
                                  : cardWidth * 0.48,
                              child: Image.asset(
                                _won
                                    ? 'assets/images/image31.png'
                                    : 'assets/images/image32.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  _won
                                      ? 'assets/images/image31.png'
                                      : 'assets/images/image32.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),

                            // BOTTOM BUTTONS (HOME & PLAY/TRY AGAIN)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 25,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildButton(
                                      text: 'HOME',
                                      imagePath: 'assets/images/red.png',
                                      width: (!_won && _isMultiplayer) ? 180 : 140,
                                      height: 50,
                                      onTap: _onHomePressed,
                                    ),
                                    if (_won || !_isMultiplayer) ...[
                                      const SizedBox(width: 10),
                                      _buildButton(
                                        text: _won ? 'PLAY AGAIN' : 'TRY AGAIN',
                                        imagePath: _won
                                            ? 'assets/images/green.png'
                                            : 'assets/images/blue.png',
                                        width: 165,
                                        height: 50,
                                        onTap: _onPlayAgainPressed,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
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
        ],
      ),
    );
  }

  Widget _buildRoundBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x8A654C34),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x3DFFFFFF), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        'ROUND ${widget.roundNumber}',
        style: GoogleFonts.lilitaOne(
          color: Colors.white,
          fontSize: 15,
          letterSpacing: 1.2,
          shadows: const [
            Shadow(
              color: Colors.black45,
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerRow({
    required String name,
    required int coins,
    required bool isWinner,
    Uint8List? avatar,
    bool isPlayer1 = true,
    bool isTopRow = true,
  }) {
    final borderColor = isTopRow
        ? const Color(0xFF00C3FF)
        : const Color(0xFFFF2E93);

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isWinner
            ? const Color(0xFFFFF7E8)
            : const Color(0x33000000),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isWinner
              ? const Color(0xFFEAD8B7)
              : const Color(0x2EFFFFFF),
          width: 1.2,
        ),
        boxShadow: isWinner
            ? const [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          // Circular Avatar
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withOpacity(0.4),
                  blurRadius: 6,
                ),
              ],
            ),
            child: ClipOval(
              child: avatar != null
                  ? Image.memory(avatar, fit: BoxFit.cover)
                  : Image.asset(
                      isPlayer1
                          ? 'assets/images/person.png'
                          : 'assets/images/player2_avatar.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey.shade300,
                        child: Icon(
                          Icons.person,
                          size: 20,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 8),

          // Name and Dashes
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Text(
                    name.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lilitaOne(
                      fontSize: 11.5,
                      color: const Color(0xFF2C241E),
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 4),
                _buildDashedProgress(isWinner: isWinner),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Coin Pill with Coin Icon
          SizedBox(
            width: 66,
            height: 28,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerRight,
              children: [
                Container(
                  width: 52,
                  height: 22,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 7),
                  decoration: BoxDecoration(
                    color: coins > 0
                        ? const Color(0xFFD4A853)
                        : const Color(0x8A8E7D6B),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    '+$coins',
                    style: GoogleFonts.lilitaOne(
                      fontSize: 12,
                      color: Colors.white,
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
                Positioned(
                  left: 0,
                  child: Image.asset(
                    'assets/images/coin.png',
                    width: 26,
                    height: 26,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFFFFC107),
                      size: 26,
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

  Widget _buildDashedProgress({required bool isWinner}) {
    final greenCount = isWinner ? 5 : 2;
    final redCount = 7 - greenCount;

    Widget dash(Color c) => Container(
      width: 9,
      height: 2.5,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(2),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ...List.generate(greenCount, (_) => dash(const Color(0xFF4CAF50))),
        ...List.generate(redCount, (_) => dash(const Color(0xFFE53935))),
      ],
    );
  }

  Widget _buildButton({
    required String text,
    required String imagePath,
    required double width,
    required double height,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(imagePath),
            fit: BoxFit.fill,
          ),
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
          text,
          style: GoogleFonts.lilitaOne(
            fontSize: 18,
            color: Colors.white,
            letterSpacing: 1.0,
            shadows: const [
              Shadow(
                color: Colors.black54,
                blurRadius: 3,
                offset: Offset(0, 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
