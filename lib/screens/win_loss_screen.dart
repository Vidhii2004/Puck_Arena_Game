import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/gameplay_tutorial_screen.dart';
import 'package:puckarena/screens/one_vs_one_game_screen.dart';
import 'package:puckarena/services/coin_manager.dart';

typedef WinScreen = WinLossScreen;
typedef LoseScreen = WinLossScreen;
typedef LooseScreen = WinLossScreen;

class WinLossScreen extends StatefulWidget {
  final bool isWin;
  final int entryFee;
  final int roundNumber;
  final String player1Name;
  final String player2Name;
  final Uint8List? player1Image;
  final String? roomCode;

  const WinLossScreen({
    super.key,
    this.isWin = true,
    this.entryFee = 100,
    this.roundNumber = 1,
    this.player1Name = 'DRY_CRAYONS',
    this.player2Name = 'CRAZY_SHOOTER',
    this.player1Image,
    this.roomCode,
  });

  @override
  State<WinLossScreen> createState() => _WinLossScreenState();
}

class _WinLossScreenState extends State<WinLossScreen>
    with SingleTickerProviderStateMixin {
  late bool _won;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  bool get _isOnline => widget.roomCode != null && widget.roomCode!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _won = widget.isWin;
    if (_won) {
      CoinManager.addCoins(150).ignore(); // async fire-and-forget — syncs to Firestore in background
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
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      _onPlayAgainPressed();
    }
  }

  void _onPlayAgainPressed() {
    final nextRound = (_isOnline || _won)
        ? widget.roundNumber + 1
        : widget.roundNumber;
    debugPrint(
      'WinLoss: round ${widget.roundNumber} -> $nextRound '
          '(online=$_isOnline won=$_won)',
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => GameplayTutorialScreen(
          roomCode: widget.roomCode,
          entryFee: widget.entryFee,
          player1Name: widget.player1Name,
          player2Name: widget.player2Name,
          player1Image: widget.player1Image,
          roundNumber: nextRound,
          showTutorialHint: false,
        ),
      ),
    );
  }

  void _toggleWinLoss() {
    setState(() => _won = !_won);
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cardWidth = (size.width * 0.90).clamp(290.0, 400.0);
    final cardHeight = cardWidth * 0.86;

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
                        top: cardWidth * 0.12,
                        bottom: 10,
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

                            Positioned(
                              left: cardWidth * 0.11,
                              right: cardWidth * 0.11,
                              top: cardHeight * 0.30,
                              child: Column(
                                children: [
                                  _buildPlayerRow(
                                    name: widget.player1Name,
                                    coins: _won ? 150 : 0,
                                    isWinner: _won,
                                    avatar: widget.player1Image,
                                    isPlayer1: true,
                                  ),
                                  SizedBox(height: 5),
                                  _buildPlayerRow(
                                    name: widget.player2Name,
                                    coins: _won ? 0 : 150,
                                    isWinner: !_won,
                                    isPlayer1: false,
                                  ),
                                ],
                              ),
                            ),

                            Positioned(
                              left: -cardWidth * 0.03,
                              right: -cardWidth * 0.03,
                              bottom: cardHeight * 0.78,
                              child: Image.asset(
                                _won
                                    ? 'assets/images/image31.png'
                                    : 'assets/images/image32.png',
                                fit: BoxFit.fitWidth,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  _won
                                      ? 'assets/images/image31.png'
                                      : 'assets/images/image32.png',
                                  fit: BoxFit.fitWidth,
                                ),
                              ),
                            ),


                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 10,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildButton(
                                      text: 'HOME',
                                      color: const Color(0xFFE53B52),
                                      width: 155,
                                      height: 51,
                                      onTap: _onHomePressed,
                                    ),
                                    const SizedBox(width: 10),
                                    _buildButton(
                                      text: _won ? 'PLAY AGAIN' : 'TRY AGAIN',
                                      color: _won
                                          ? const Color(0xFF34C759)
                                          : const Color(0xFF4E6EFC),
                                      width: 186,
                                      height: 51,
                                      onTap: _onPlayAgainPressed,
                                    ),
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

  Widget _buildPlayerRow({
    required String name,
    required int coins,
    required bool isWinner,
    Uint8List? avatar,
    bool isPlayer1 = true,
  }) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isWinner
              ? const Color(0xFFF8F8F8).withOpacity(0.85)
              : const Color(0xFF121212).withOpacity(0.28),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isWinner
                ? const Color(0xFFF8F8F8)
                : const Color(0xFFB59467).withOpacity(0.6),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(1.5),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: avatar != null
                    ? Image.memory(avatar, fit: BoxFit.cover)
                    : Image.asset(
                  isPlayer1
                      ? 'assets/images/player1_avatar.png'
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

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.lilitaOne(
                        fontSize: 10.5,
                        color: const Color(0xFF3E2723),
                        letterSpacing: 0.4,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _buildDashedProgress(isWinner: isWinner),
                ],
              ),
            ),

            const SizedBox(width: 8),

            SizedBox(
              width: 62,
              height: 26,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerRight,
                children: [
                  Container(
                    width: 50,
                    height: 20,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9C9C9C).withOpacity(0.85),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '+$coins',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 11,
                        color: Colors.white,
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
    required Color color,
    required double width,
    required double height,
    required VoidCallback onTap,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: Colors.white.withOpacity(0.35),
                width: 1.2,
              ),
            ),
            child: Text(
              text,
              style: GoogleFonts.lilitaOne(
                color: Colors.white,
                fontSize: 17,
                letterSpacing: 0.8,
                shadows: const [
                  Shadow(color: Colors.black38, offset: Offset(0, 1.5)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}