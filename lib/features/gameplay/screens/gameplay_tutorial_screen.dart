import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/gameplay/screens/one_vs_one_game_screen.dart';

class GameplayTutorialScreen extends StatefulWidget {
  final int entryFee;
  final String? roomCode;
  final String player1Name;
  final String player2Name;
  final Uint8List? player1Image;
  final int roundNumber;
  final bool showTutorialHint;
  final bool vsBot;

  const GameplayTutorialScreen({
    super.key,
    this.entryFee = 100,
    this.roomCode,
    this.player1Name = 'JOHN_SNOW',
    this.player2Name = 'QUESTANURIA',
    this.player1Image,
    this.roundNumber = 1,
    this.showTutorialHint = false,
    this.vsBot = false,
  });

  @override
  State<GameplayTutorialScreen> createState() => _GameplayTutorialScreenState();
}

class _GameplayTutorialScreenState extends State<GameplayTutorialScreen> {
  bool _navigated = false;
  Timer? _autoStartTimer;

  static const List<Offset> _whitePucks = [
    Offset(0.154, 0.157),
    Offset(0.338, 0.179),
    Offset(0.496, 0.150),
    Offset(0.658, 0.180),
    Offset(0.828, 0.160),
  ];

  static const List<Offset> _blackPucks = [
    Offset(0.168, 0.860),
    Offset(0.316, 0.830),
    Offset(0.494, 0.855),
    Offset(0.662, 0.830),
    Offset(0.805, 0.855),
  ];

  @override
  void initState() {
    super.initState();
    // Auto-start after 2.5 seconds if user does not tap
    _autoStartTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) _startLiveMatch(context);
    });
  }

  @override
  void dispose() {
    _autoStartTimer?.cancel();
    super.dispose();
  }

  void _startLiveMatch(BuildContext context) {
    if (_navigated) return;
    _navigated = true;
    _autoStartTimer?.cancel();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, _, __) => OneVsOneGameScreen(
          roomCode: widget.roomCode,
          entryFee: widget.entryFee,
          player1Name: widget.player1Name,
          player2Name: widget.player2Name,
          player1Image: widget.player1Image,
          roundNumber: widget.roundNumber,
          showTutorialHint: widget.showTutorialHint,
          vsBot: widget.vsBot,
        ),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _startLiveMatch(context),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _startLiveMatch(context),
          onTap: () => _startLiveMatch(context),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/bgimage.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFF0F1E36)),
              ),

              SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 6),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLeftPlayerCard(),
                          _buildRightPlayerCard(),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'ROUND ${widget.roundNumber}',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 24,
                        color: Colors.white,
                        letterSpacing: 1.5,
                        shadows: const [
                          Shadow(
                            color: Color(0xCC000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const ratio = 2.123;
                          double boardWidth = constraints.maxWidth - 44;
                          double boardHeight = boardWidth * ratio;

                          if (boardHeight > constraints.maxHeight - 12) {
                            boardHeight = constraints.maxHeight - 12;
                            boardWidth = boardHeight / ratio;
                          }

                          final puckW = boardWidth * 0.161;
                          final puckH = puckW * (33.0 / 38.0);

                          return Center(
                            child: SizedBox(
                              width: boardWidth,
                              height: boardHeight,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned.fill(
                                    child: Image.asset(
                                      'assets/images/figma_board_tutorial.png',
                                      fit: BoxFit.fill,
                                      filterQuality: FilterQuality.high,
                                      errorBuilder: (_, __, ___) => Image.asset(
                                        'assets/images/board_clean.png',
                                        fit: BoxFit.fill,
                                      ),
                                    ),
                                  ),

                                  Positioned(
                                    left: boardWidth * 0.08,
                                    right: boardWidth * 0.08,
                                    top: boardHeight * 0.118,
                                    child: _buildBoardLine(),
                                  ),

                                  Positioned(
                                    left: boardWidth * 0.08,
                                    right: boardWidth * 0.08,
                                    top: boardHeight * 0.892,
                                    child: _buildBoardLine(),
                                  ),

                                  for (final p in _whitePucks)
                                    Positioned(
                                      left: p.dx * boardWidth - puckW / 2,
                                      top: p.dy * boardHeight - puckH / 2,
                                      child: _buildPuck(
                                        width: puckW,
                                        height: puckH,
                                        isWhite: true,
                                      ),
                                    ),

                                  for (final p in _blackPucks)
                                    Positioned(
                                      left: p.dx * boardWidth - puckW / 2,
                                      top: p.dy * boardHeight - puckH / 2,
                                      child: _buildPuck(
                                        width: puckW,
                                        height: puckH,
                                        isWhite: false,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoardLine() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 2.2,
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        Container(height: 1.2, color: const Color(0x88FFFFFF)),
      ],
    );
  }

  Widget _buildPuck({
    required double width,
    required double height,
    required bool isWhite,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        isWhite
            ? 'assets/images/puck_white.png'
            : 'assets/images/puck_black.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.4),
              radius: 0.9,
              colors: isWhite
                  ? const [
                      Color(0xFFFFFFFF),
                      Color(0xFFE4E4E4),
                      Color(0xFFBDBDBD),
                    ]
                  : const [
                      Color(0xFF4A4A4A),
                      Color(0xFF1A1A1A),
                      Color(0xFF000000),
                    ],
              stops: const [0.0, 0.7, 1.0],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 4,
                offset: Offset(0, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeftPlayerCard() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 46,
          child: Stack(
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 32),
                child: _buildRankPill('RANK #12121'),
              ),
              _buildAvatar(
                child: widget.player1Image != null
                    ? Image.memory(widget.player1Image!, fit: BoxFit.cover)
                    : Image.asset(
                        'assets/images/hud_avatar_left.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.person, color: Colors.white),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 36),
          child: _buildStatusDashes(const [
            true,
            true,
            false,
            true,
            false,
            true,
            false,
          ]),
        ),
      ],
    );
  }

  Widget _buildRightPlayerCard() {
    return Column(
      mainAxisSize: CrossAxisAlignment.end == CrossAxisAlignment.end
          ? MainAxisSize.min
          : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          height: 46,
          child: Stack(
            alignment: Alignment.centerRight,
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 32),
                child: _buildRankPill('RANK #1212'),
              ),
              _buildAvatar(
                child: Image.asset(
                  'assets/images/hud_avatar_right.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.person, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(right: 36),
          child: _buildStatusDashes(const [
            false,
            true,
            false,
            true,
            false,
            true,
            false,
          ]),
        ),
      ],
    );
  }

  Widget _buildRankPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFE6EDF3),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: GoogleFonts.lilitaOne(
          color: const Color(0xFF262930),
          fontSize: 12,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildAvatar({required Widget child}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(child: child),
    );
  }

  Widget _buildStatusDashes(List<bool> statuses) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(statuses.length, (index) {
        final color = statuses[index]
            ? const Color(0xFF4EE36F)
            : const Color(0xFFE53935);

        return Container(
          width: 7.5,
          height: 3.5,
          margin: const EdgeInsets.symmetric(horizontal: 1.2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 2.5,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        );
      }),
    );
  }
}
