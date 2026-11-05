import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/gameplay_tutorial_screen.dart';

class RankedGameReadyScreen extends StatefulWidget {
  final int entryFee;
  final String? roomCode;
  final String player1Name;
  final String player2Name;
  final Uint8List? player1Image;
  final int roundNumber;

  const RankedGameReadyScreen({
    super.key,
    this.entryFee = 100,
    this.roomCode,
    this.player1Name = 'JOHN_SNOW',
    this.player2Name = 'QUESTANURIA',
    this.player1Image,
    this.roundNumber = 1,
  });

  @override
  State<RankedGameReadyScreen> createState() => _RankedGameReadyScreenState();
}

class _RankedGameReadyScreenState extends State<RankedGameReadyScreen>
    with SingleTickerProviderStateMixin {
  // Countdown: 3 -> 2 -> 1 -> start match
  int _countdown = 3;
  Timer? _countdownTimer;

  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.4,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40,
      ),
    ]).animate(_pulseController);

    _pulseController.forward(from: 0.0);

    _countdownTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;

      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
        _pulseController.forward(from: 0.0);
      } else {
        timer.cancel();
        _navigateToGameMatch();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _navigateToGameMatch() {
    _countdownTimer?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => GameplayTutorialScreen(
          roomCode: widget.roomCode,
          entryFee: widget.entryFee,
          player1Name: widget.player1Name,
          player2Name: widget.player2Name,
          player1Image: widget.player1Image,
          roundNumber: widget.roundNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _navigateToGameMatch,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildBackground(),

            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),

                  _buildTopBanner(),

                  const SizedBox(height: 6),

                  _buildFeePill(),

                  const SizedBox(height: 12),

                  _buildVersusSection(),

                  const SizedBox(height: 10),

                  _buildCountdownSection(),

                  const Spacer(),

                  _buildArenaBoard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackground() {
    return Image.asset(
      'assets/images/bgimage.png',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(color: const Color(0xFF140D07));
      },
    );
  }

  Widget _buildTopBanner() {
    return SizedBox(
      height: 154,
      width: 297,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/ranked_game_banner_bg_hd.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Image.asset(
                'assets/images/ranked_game_banner_bg.png',
                fit: BoxFit.contain,
              );
            },
          ),

          Padding(
            padding: const EdgeInsets.only(top: 36),
            child: Text(
              'RANKED GAME',
              style: GoogleFonts.lilitaOne(
                fontSize: 32,
                fontWeight: FontWeight(400),
                color: Colors.white,
                letterSpacing: 1.5,
                shadows: const [
                  Shadow(
                    color: Color(0xFF003366),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x8A102A45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/coin.png',
            width: 20,
            height: 20,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text(
            '${widget.entryFee}',
            style: GoogleFonts.lilitaOne(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 1.0,
              shadows: const [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 4,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Image.asset(
            'assets/images/coin.png',
            width: 20,
            height: 20,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }

  Widget _buildVersusSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildPlayerAvatar(
            name: widget.player1Name,
            borderColor: const Color(0xFF00C3FF),
            glowColor: const Color(0x9900C3FF),
            imageAsset: 'assets/images/player1_avatar.png',
            customImage: widget.player1Image,
          ),

          const SizedBox(width: 14),

          SizedBox(
            width: 65,
            height: 65,
            child: Image.asset(
              'assets/images/vs.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Text(
                  'VS',
                  style: TextStyle(
                    color: Colors.orange,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
          ),

          const SizedBox(width: 14),

          _buildPlayerAvatar(
            name: widget.player2Name,
            borderColor: const Color(0xFFFF2E93),
            glowColor: const Color(0x99FF2E93),
            imageAsset: 'assets/images/player2_avatar.png',
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerAvatar({
    required String name,
    required Color borderColor,
    required Color glowColor,
    required String imageAsset,
    Uint8List? customImage,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 3.5),
                boxShadow: [
                  BoxShadow(color: glowColor, blurRadius: 14, spreadRadius: 2),
                ],
              ),
              child: ClipOval(
                child: customImage != null
                    ? Image.memory(customImage, fit: BoxFit.cover)
                    : Image.asset(
                        imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/images/person.png',
                            fit: BoxFit.cover,
                          );
                        },
                      ),
              ),
            ),

            Positioned(
              bottom: -11,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  name,
                  style: GoogleFonts.lilitaOne(
                    color: const Color(0xFF212B36),
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildCountdownSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'READY?',
          style: GoogleFonts.lilitaOne(
            fontSize: 32,
            color: Colors.white,
            letterSpacing: 2.0,
            shadows: const [
              Shadow(
                color: Color(0xFF0D47A1),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
              Shadow(
                color: Colors.black87,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        ScaleTransition(
          scale: _scaleAnimation,
          child: Text(
            '$_countdown',
            style: GoogleFonts.lilitaOne(
              fontSize: 56,
              color: const Color(0xFFFFD54F),
              letterSpacing: 2.0,
              shadows: const [
                Shadow(
                  color: Color(0xFFD84315),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
                Shadow(
                  color: Colors.black87,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArenaBoard() {
    return SizedBox(
      width: double.infinity,
      height: 200,
      child: Image.asset(
        'assets/images/board_ready_3d_hd.png',
        fit: BoxFit.fill,
        alignment: Alignment.bottomCenter,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset(
            'assets/images/board_ready_3d.png',
            fit: BoxFit.fill,
          );
        },
      ),
    );
  }
}
