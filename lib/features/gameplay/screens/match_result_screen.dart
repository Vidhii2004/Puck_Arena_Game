import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum MatchResult { win, lose, draw }

class ResultScreen extends StatelessWidget {
  final MatchResult result;
  final String playerName;
  final String opponentName;
  final Uint8List? playerImage;
  final int playerCoins;
  final int opponentCoins;
  final List<bool> playerForm;
  final List<bool> opponentForm;
  final VoidCallback onHome;
  final VoidCallback onPlayAgain;

  const ResultScreen({
    super.key,
    required this.result,
    required this.playerName,
    required this.opponentName,
    required this.onHome,
    required this.onPlayAgain,
    this.playerImage,
    this.playerCoins = 0,
    this.opponentCoins = 0,
    this.playerForm = const [true, true, true, true, false, true, false],
    this.opponentForm = const [true, false, true, false, true, false, true],
  });

  String get title {
    switch (result) {
      case MatchResult.win:
        return 'YOU WIN!';
      case MatchResult.lose:
        return 'YOU LOSE';
      case MatchResult.draw:
        return 'DRAW';
    }
  }

  Color get ribbonColor {
    switch (result) {
      case MatchResult.win:
        return const Color(0xFF2B6FE0);
      case MatchResult.lose:
        return const Color(0xFFB02A37);
      case MatchResult.draw:
        return const Color(0xFF5C6B80);
    }
  }

  List<Color> get titleGradient {
    switch (result) {
      case MatchResult.win:
        return const [Color(0xFFFFF176), Color(0xFFFFA81F)];
      case MatchResult.lose:
        return const [Color(0xFFFFD0D0), Color(0xFFFF7B7B)];
      case MatchResult.draw:
        return const [Color(0xFFFFFFFF), Color(0xFFB8C4D6)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = min(MediaQuery.of(context).size.width - 32, 360.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0F1E36),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF2A4A7A), Color(0xFF0B1426)],
                ),
              ),
            ),
          ),
          Container(color: Colors.black.withValues(alpha: 0.45)),

          Center(
            child: SingleChildScrollView(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1.0),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: SizedBox(width: width, child: buildCard()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCard() {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // 1. wooden panel (leaves room at the top for mascots + banner)
        Padding(padding: const EdgeInsets.only(top: 80), child: buildPanel()),

        Positioned(
          top: 0,
          left: 20,
          right: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              mascot(
                'assets/images/result_mascot_left.png',
                Colors.white,
                -0.08,
              ),
              mascot(
                'assets/images/result_mascot_right.png',
                const Color(0xFF2B2B33),
                0.08,
              ),
            ],
          ),
        ),

        Positioned(top: 52, child: buildBanner()),
      ],
    );
  }

  Widget mascot(String path, Color fallbackColor, double tilt) {
    return Transform.rotate(
      angle: tilt,
      child: SizedBox(
        width: 90,
        height: 90,
        child: Image.asset(
          path,
          fit: BoxFit.contain,
          errorBuilder: (c, e, s) => Container(
            decoration: BoxDecoration(
              color: fallbackColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black26, width: 3),
            ),
            child: Icon(
              Icons.emoji_events_rounded,
              color: fallbackColor == Colors.white
                  ? const Color(0xFFFFB300)
                  : Colors.amber,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 6),
      decoration: BoxDecoration(
        color: ribbonColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFC83D), width: 4),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Stack(
        children: [
          Text(
            title,
            style: GoogleFonts.lilitaOne(
              fontSize: 44,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 7
                ..strokeJoin = StrokeJoin.round
                ..color = const Color(0xFF14295C),
            ),
          ),
          ShaderMask(
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: titleGradient,
            ).createShader(rect),
            child: Text(
              title,
              style: GoogleFonts.lilitaOne(fontSize: 44, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 40, 12, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9812F), Color(0xFFA9571A)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF7A3A0F), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 20, 10, 20),
            decoration: BoxDecoration(
              color: const Color(0xFFF3DDB0),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2C58A), width: 2),
            ),
            child: Column(
              children: [
                playerRow(
                  name: playerName,
                  image: playerImage,
                  ringColor: const Color(0xFF2C86DE),
                  coins: playerCoins,
                  form: playerForm,
                  highlight: result == MatchResult.win,
                ),
                const SizedBox(height: 12),
                playerRow(
                  name: opponentName,
                  ringColor: const Color(0xFFFF5E99),
                  coins: opponentCoins,
                  form: opponentForm,
                  highlight: result == MatchResult.lose,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: gameButton(
                  label: 'HOME',
                  top: const Color(0xFFF2485A),
                  bottom: const Color(0xFFB5222F),
                  onTap: onHome,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: gameButton(
                  label: 'PLAY AGAIN',
                  top: const Color(0xFF3FE070),
                  bottom: const Color(0xFF1E9B45),
                  onTap: onPlayAgain,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget playerRow({
    required String name,
    Uint8List? image,
    required Color ringColor,
    required int coins,
    required List<bool> form,
    required bool highlight,
  }) {
    final coinText = coins >= 0 ? '+$coins' : '-${coins.abs()}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFE9D3A0) : const Color(0xFFD9C597),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? const Color(0xFFFFC83D) : const Color(0xFFC9B27E),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(shape: BoxShape.circle, color: ringColor),
            child: ClipOval(
              child: image != null
                  ? Image.memory(image, fit: BoxFit.cover)
                  : Container(
                      color: ringColor,
                      child: const Icon(Icons.person, color: Colors.white),
                    ),
            ),
          ),
          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F1E2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lilitaOne(
                      fontSize: 11,
                      color: const Color(0xFF3A2A1A),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final won in form)
                      Container(
                        margin: const EdgeInsets.only(right: 3),
                        width: 12,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: won
                              ? const Color(0xFF23BB58)
                              : const Color(0xFFBB2D35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
            decoration: BoxDecoration(
              color: const Color(0xFF8A7355),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: Color(0xFFFFC83D),
                  size: 24,
                ),
                const SizedBox(width: 4),
                Text(
                  coinText,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Chunky 3D game button
  Widget gameButton({
    required String label,
    required Color top,
    required Color bottom,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: bottom,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Colors.black38,
              blurRadius: 4,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: top,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: GoogleFonts.lilitaOne(
              fontSize: 15,
              color: Colors.white,
              shadows: const [
                Shadow(color: Colors.black38, offset: Offset(0, 1.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
