import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/gameplay/screens/one_vs_one_game_screen.dart';
import 'package:puckarena/core/services/user_manager.dart';

class RankedGameReadyScreen extends StatefulWidget {
  final int entryFee;
  final String? roomCode;
  final String player1Name;
  final String player2Name;
  final Uint8List? player1Image;
  final int roundNumber;
  final int totalRounds;
  final String? player1DeviceName;
  final String? player2DeviceName;
  final bool isRealDevice;
  final bool? isHost;
  final String? title;

  const RankedGameReadyScreen({
    super.key,
    this.entryFee = 100,
    this.roomCode,
    this.player1Name = 'JOHN_SNOW',
    this.player2Name = 'OPPONENT',
    this.player1Image,
    this.roundNumber = 1,
    this.totalRounds = 1,
    this.player1DeviceName,
    this.player2DeviceName,
    this.isRealDevice = false,
    this.isHost,
    this.title,
  });

  @override
  State<RankedGameReadyScreen> createState() => _RankedGameReadyScreenState();
}

class _RankedGameReadyScreenState extends State<RankedGameReadyScreen>
    with SingleTickerProviderStateMixin {
  int _countdown = 3;
  Timer? _countdownTimer;

  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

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

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _countdownTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String _resolvePlayer1Name() {
    if (widget.player1Name.trim().isNotEmpty &&
        widget.player1Name != 'JOHN_SNOW') {
      return widget.player1Name.trim();
    }
    if (UserManager.username.isNotEmpty &&
        UserManager.username != 'JOHN_SNOW') {
      return UserManager.username;
    }
    if (widget.player1DeviceName != null &&
        widget.player1DeviceName!.trim().isNotEmpty &&
        widget.player1DeviceName != 'My Device' &&
        widget.player1DeviceName != 'Mobile Device') {
      return widget.player1DeviceName!.trim();
    }
    return widget.player1Name.trim().isNotEmpty
        ? widget.player1Name.trim()
        : 'PLAYER 1';
  }

  String _resolvePlayer2Name() {
    if (widget.player2Name.trim().isNotEmpty &&
        widget.player2Name != 'Opponent' &&
        widget.player2Name != 'OPPONENT' &&
        widget.player2Name != 'REAL_PLAYER') {
      return widget.player2Name.trim();
    }
    if (widget.player2DeviceName != null &&
        widget.player2DeviceName!.trim().isNotEmpty &&
        widget.player2DeviceName != 'Nearby Device' &&
        widget.player2DeviceName != 'Connected Device' &&
        widget.player2DeviceName != 'Real Mobile Device') {
      return widget.player2DeviceName!.trim();
    }
    return widget.player2Name.trim().isNotEmpty
        ? widget.player2Name.trim()
        : 'PLAYER 2';
  }

  void _navigateToGameMatch() {
    _countdownTimer?.cancel();
    final p1 = _resolvePlayer1Name();
    final p2 = _resolvePlayer2Name();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => OneVsOneGameScreen(
          roomCode: widget.roomCode,
          entryFee: widget.entryFee,
          player1Name: p1,
          player2Name: p2,
          player1Image: widget.player1Image,
          roundNumber: widget.roundNumber,
          totalRounds: widget.totalRounds,
          player1DeviceName: widget.player1DeviceName,
          player2DeviceName: widget.player2DeviceName,
          isHost: widget.isHost,
          title: widget.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildBackground(),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 6),

                _buildTopBanner(),

                const SizedBox(height: 4),

                _buildFeePill(),

                const SizedBox(height: 14),

                _buildVersusSection(),

                const SizedBox(height: 14),

                _buildCountdownSection(),

                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Image.asset(
      'assets/images/readyimage.png',
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
      errorBuilder: (context, error, stackTrace) {
        return Container(color: const Color(0xFF140D07));
      },
    );
  }

  Widget _buildTopBanner() {
    return SizedBox(
      height: 122,
      width: 250,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/ranked_game_banner_bg_hd.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Image.asset(
                'assets/images/ranked_game_banner_bg.png',
                fit: BoxFit.contain,
              );
            },
          ),

          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: Text(
              widget.title ?? 'RANKED GAME',
              style: GoogleFonts.lilitaOne(
                fontSize: 22,
                color: Colors.white,
                letterSpacing: 1.2,
                shadows: const [
                  Shadow(
                    color: Color(0xFF002244),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x8018385C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33FFFFFF), width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/coin.png',
            width: 22,
            height: 22,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text(
            '${widget.entryFee}',
            style: GoogleFonts.lilitaOne(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 0.8,
              shadows: const [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 3,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Image.asset(
            'assets/images/coin.png',
            width: 22,
            height: 22,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }

  Widget _buildVersusSection() {
    final String p1 = _resolvePlayer1Name();
    final String p2 = _resolvePlayer2Name();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildPlayerAvatar(
            name: p1,
            borderColor: const Color(0xFF00C3FF),
            glowColor: const Color(0x8000C3FF),
            imageAsset: 'assets/images/person.png',
            customImage: widget.player1Image ?? UserManager.profileImage,
          ),

          const SizedBox(width: 14),

          SizedBox(
            width: 68,
            height: 68,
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
            name: p2,
            borderColor: const Color(0xFFFF2E93),
            glowColor: const Color(0x80FF2E93),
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
              width: 74,
              height: 74,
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
              bottom: -9,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 105),
                  child: Text(
                    name.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lilitaOne(
                      color: const Color(0xFF212B36),
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
            fontSize: 34,
            color: Colors.white,
            letterSpacing: 1.5,
            shadows: const [
              Shadow(
                color: Color(0xFF0A4595),
                blurRadius: 2,
                offset: Offset(0, 3),
              ),
              Shadow(
                color: Color(0xFF002255),
                blurRadius: 8,
                offset: Offset(0, 5),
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
              fontSize: 52,
              color: const Color(0xFFFFD54F),
              letterSpacing: 1.5,
              shadows: const [
                Shadow(
                  color: Color(0xFFD84315),
                  blurRadius: 2,
                  offset: Offset(0, 3),
                ),
                Shadow(
                  color: Color(0xFF6A1B00),
                  blurRadius: 8,
                  offset: Offset(0, 5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
