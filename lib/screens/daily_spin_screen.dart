import 'package:puckarena/screens/inventory_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:puckarena/services/user_manager.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/bottomnavbar.dart';
import 'package:puckarena/screens/tournament_screen.dart';
import 'package:puckarena/screens/leaderboard_ranked_screen.dart';

enum PrizeType { coin, note }

class WheelPrize {
  final String amount;
  final int value;
  final PrizeType type;
  final Color sliceColor;
  final String imagePath;

  const WheelPrize({
    required this.amount,
    required this.value,
    required this.type,
    required this.sliceColor,
    required this.imagePath,
  });
}

class DailySpinScreen extends StatefulWidget {
  final int initialCoins;
  final int initialNotes;

  const DailySpinScreen({
    super.key,
    this.initialCoins = 1500,
    this.initialNotes = 12,
  });

  @override
  State<DailySpinScreen> createState() => _DailySpinScreenState();
}

class _DailySpinScreenState extends State<DailySpinScreen>
    with TickerProviderStateMixin {
  late int coins;
  late int notes;


  final List<WheelPrize> prizes = const [
    WheelPrize(
      amount: '10',
      value: 10,
      type: PrizeType.coin,
      sliceColor: Color(0xFFF43F6E),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '100',
      value: 100,
      type: PrizeType.coin,
      sliceColor: Color(0xFFFFFFFF),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '3',
      value: 3,
      type: PrizeType.note,
      sliceColor: Color(0xFFF43F6E),
      imagePath: 'assets/images/spinnote.png',
    ),
    WheelPrize(
      amount: '50',
      value: 50,
      type: PrizeType.coin,
      sliceColor: Color(0xFFFFFFFF),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '5',
      value: 5,
      type: PrizeType.note,
      sliceColor: Color(0xFFF43F6E),
      imagePath: 'assets/images/spinnote.png',
    ),
    WheelPrize(
      amount: '300',
      value: 300,
      type: PrizeType.coin,
      sliceColor: Color(0xFFFFFFFF),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '1000',
      value: 1000,
      type: PrizeType.coin,
      sliceColor: Color(0xFFF43F6E),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '2',
      value: 2,
      type: PrizeType.note,
      sliceColor: Color(0xFFFFFFFF),
      imagePath: 'assets/images/spinnote.png',
    ),
    WheelPrize(
      amount: '500',
      value: 500,
      type: PrizeType.coin,
      sliceColor: Color(0xFFF43F6E),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '50',
      value: 50,
      type: PrizeType.coin,
      sliceColor: Color(0xFFFFFFFF),
      imagePath: 'assets/images/spincoin.png',
    ),
    WheelPrize(
      amount: '1',
      value: 1,
      type: PrizeType.note,
      sliceColor: Color(0xFFF43F6E),
      imagePath: 'assets/images/spinnote.png',
    ),
    WheelPrize(
      amount: '200',
      value: 200,
      type: PrizeType.coin,
      sliceColor: Color(0xFFFFFFFF),
      imagePath: 'assets/images/spincoin.png',
    ),
  ];

  late AnimationController _spinController;
  late Animation<double> _spinAnimation;

  late AnimationController _bulbController;

  double _pointerDeflection = 0.0;
  double _lastWheelAngle = 0.0;

  double _currentWheelAngle = 0.0;
  bool _isSpinning = false;
  bool _isButtonPressed = false;

  bool _isLoadingCooldown = true;
  Duration _remainingCooldown = Duration.zero;
  Timer? _cooldownTimer;

  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    coins = CoinManager.coins;
    notes = widget.initialNotes;

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4600),
    );

    _bulbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _spinController.addListener(_onSpinUpdate);
    _spinController.addStatusListener(_onSpinStatus);

    _checkCooldownFromCloud();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _spinController.dispose();
    _bulbController.dispose();
    super.dispose();
  }

  Future<void> _checkCooldownFromCloud() async {
    try {
      final uid = UserManager.uid.isNotEmpty
          ? UserManager.uid
          : 'default_device';

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data.containsKey('lastSpinTimestamp')) {
          final timestamp = data['lastSpinTimestamp'] as Timestamp?;
          if (timestamp != null) {
            final lastSpinTime = timestamp.toDate();
            final now = DateTime.now();
            final elapsed = now.difference(lastSpinTime);
            const cooldownDuration = Duration(hours: 24);

            if (elapsed < cooldownDuration) {
              _remainingCooldown = cooldownDuration - elapsed;
              _startCooldownTimer();
            } else {
              _remainingCooldown = Duration.zero;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error reading cloud spin cooldown: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingCooldown = false;
        });
      }
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remainingCooldown.inSeconds > 1) {
          _remainingCooldown -= const Duration(seconds: 1);
        } else {
          _remainingCooldown = Duration.zero;
          timer.cancel();
        }
      });
    });
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${hours}H ${minutes}M ${seconds}S';
  }

  void _onSpinUpdate() {
    setState(() {
      _currentWheelAngle = _spinAnimation.value;

      final double deltaAngle = _currentWheelAngle - _lastWheelAngle;
      _lastWheelAngle = _currentWheelAngle;

      const double sliceRads = math.pi / 6;
      final double modAngle = (_currentWheelAngle % sliceRads) / sliceRads;

      if (deltaAngle > 0.001) {
        if (modAngle < 0.25) {
          _pointerDeflection = math.sin(modAngle / 0.25 * math.pi) * 0.09;
        } else {
          _pointerDeflection = 0.0;
        }
      } else {
        _pointerDeflection = 0.0;
      }
    });
  }

  void _onSpinStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      setState(() {
        _isSpinning = false;
        _pointerDeflection = 0.0;
      });

      final int winningIndex = _calculateWinningSector(_currentWheelAngle);
      final WheelPrize wonPrize = prizes[winningIndex];

      HapticFeedback.heavyImpact();

      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          _showWinPopup(wonPrize);
        }
      });
    }
  }

  int _calculateWinningSector(double angle) {
    const double sliceRads = math.pi / 6;
    final double norm = angle % (2 * math.pi);

    final int index = ((norm + sliceRads / 2) ~/ sliceRads) % 12;
    return index;
  }

  void _startSpin() {
    if (_isSpinning) return;

    if (_remainingCooldown > Duration.zero) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Daily spin on cooldown! Ready in ${_formatDuration(_remainingCooldown)}',
            style: GoogleFonts.lilitaOne(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFC62828),
          duration: const Duration(milliseconds: 1600),
        ),
      );
      return;
    }

    setState(() {
      _isSpinning = true;
    });

    _remainingCooldown = const Duration(hours: 24);
    _startCooldownTimer();

    try {
      final uid = UserManager.uid.isNotEmpty
          ? UserManager.uid
          : 'default_device';
      FirebaseFirestore.instance.collection('users').doc(uid).set({
        'lastSpinTimestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error updating cloud spin timestamp: $e');
    }

    HapticFeedback.mediumImpact();

    final int targetIndex = _pickWeightedPrizeIndex();

    final int fullRotations = 6 + _random.nextInt(3);
    const double sliceRads = math.pi / 6;

    final double jitter = (_random.nextDouble() - 0.5) * (sliceRads * 0.35);

    final double targetRelativeAngle = targetIndex * sliceRads + jitter;

    final double currentMod = _currentWheelAngle % (2 * math.pi);
    double delta = targetRelativeAngle - currentMod;
    if (delta < 0) {
      delta += 2 * math.pi;
    }
    final double finalAngle =
        _currentWheelAngle + (fullRotations * 2 * math.pi) + delta;

    _lastWheelAngle = _currentWheelAngle;

    _spinAnimation = Tween<double>(begin: _currentWheelAngle, end: finalAngle)
        .animate(
          CurvedAnimation(
            parent: _spinController,
            curve: const Cubic(0.2, 0.85, 0.15, 1.0),
          ),
        );

    _spinController.forward(from: 0.0);
  }

  int _pickWeightedPrizeIndex() {

    final weights = [30, 15, 5, 12, 2, 5, 1, 7, 2, 10, 8, 8];
    final totalWeight = weights.reduce((a, b) => a + b);
    int roll = _random.nextInt(totalWeight);
    for (int i = 0; i < weights.length; i++) {
      roll -= weights[i];
      if (roll < 0) {
        return i;
      }
    }
    return 0;
  }

  void _showWinPopup(WheelPrize prize) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Reward',
      barrierColor: Colors.black.withOpacity(0.75),
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (context, anim1, anim2) {
        return _RewardCelebrationDialog(
          prize: prize,
          onClaim: () {
            Navigator.pop(context);
            if (prize.type == PrizeType.coin) {
              CoinManager.addCoins(prize.value).ignore(); // async fire-and-forget
            }
            setState(() {
              if (prize.type == PrizeType.coin) {
                coins = CoinManager.coins;
              } else {
                notes += prize.value;
              }
            });
            HapticFeedback.lightImpact();
          },
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutBack,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.65, end: 1.0).animate(curved),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    final double wheelRadius = (screenWidth * 0.64).clamp(230.0, 310.0);
    final double wheelCenterY = (screenHeight * 0.035).clamp(15.0, 38.0);
    final double wheelCenterX = screenWidth / 2;


    final double wheelBottomRimY = wheelCenterY + wheelRadius;
    final double pointerWidth = 54.0;
    final double pointerHeight = 62.0;
    final double pointerTopY = wheelBottomRimY - 26.0;

    final double buttonTopY = pointerTopY + pointerHeight + 20.0;
    final double buttonWidth = 230.0;
    final double buttonHeight = 52.0;

    return PopScope(
      canPop: !_isSpinning,
      child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2C1E14), Color(0xFF140D09)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              );
            },
          ),

          Positioned(
            left: wheelCenterX - wheelRadius,
            top: wheelCenterY - wheelRadius,
            width: wheelRadius * 2,
            height: wheelRadius * 2,
            child: Transform.rotate(
              angle: _currentWheelAngle,
              alignment: Alignment.center,
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size(wheelRadius * 2, wheelRadius * 2),
                    painter: _WheelSlicesPainter(
                      prizes: prizes,
                      radius: wheelRadius,
                    ),
                  ),

                  ...List.generate(prizes.length, (i) {
                    final prize = prizes[i];

                    final double rayAngle = -i * (math.pi / 6);
                    final double sliceBoxWidth = wheelRadius * 0.44;

                    return Positioned(
                      left: wheelRadius - sliceBoxWidth / 2,
                      top: wheelRadius,
                      child: Transform.rotate(
                        angle: rayAngle,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: sliceBoxWidth,
                          height: wheelRadius,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(height: wheelRadius * 0.25),
                              Text(
                                prize.amount,
                                maxLines: 1,
                                style: GoogleFonts.lilitaOne(
                                  fontSize: prize.amount.length > 2 ? 17 : 21,
                                  color: Colors.white,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black87,
                                      offset: Offset(0, 2),
                                      blurRadius: 3,
                                    ),
                                    Shadow(
                                      color: Colors.black54,
                                      offset: Offset(-1, -1),
                                      blurRadius: 1,
                                    ),
                                    Shadow(
                                      color: Colors.black54,
                                      offset: Offset(1, -1),
                                      blurRadius: 1,
                                    ),
                                    Shadow(
                                      color: Colors.black54,
                                      offset: Offset(-1, 1),
                                      blurRadius: 1,
                                    ),
                                    Shadow(
                                      color: Colors.black54,
                                      offset: Offset(1, 1),
                                      blurRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              prize.type == PrizeType.coin
                                  ? Image.asset(
                                      prize.imagePath,
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.contain,
                                    )
                                  : Image.asset(
                                      prize.imagePath,
                                      width: 48,
                                      height: 32,
                                      fit: BoxFit.contain,
                                    ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          Positioned(
            left: wheelCenterX - wheelRadius,
            top: wheelCenterY - wheelRadius,
            width: wheelRadius * 2,
            height: wheelRadius * 2,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _bulbController,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size(wheelRadius * 2, wheelRadius * 2),
                    painter: _WheelBezelPainter(
                      radius: wheelRadius,
                      bulbPhase: _bulbController.value,
                      isSpinning: _isSpinning,
                    ),
                  );
                },
              ),
            ),
          ),

          Positioned(
            left: wheelCenterX - pointerWidth / 2,
            top: pointerTopY,
            width: pointerWidth,
            height: pointerHeight,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: _pointerDeflection,
                alignment: Alignment.bottomCenter,
                child: CustomPaint(
                  size: Size(pointerWidth, pointerHeight),
                  painter: _YellowPointerPainter(),
                ),
              ),
            ),
          ),

          Positioned(
            left: wheelCenterX - buttonWidth / 2,
            top: buttonTopY,
            width: buttonWidth,
            height: buttonHeight,
            child: _buildSpinButton(),
          ),

          Positioned(
            left: 0,
            right: 0,
            top: buttonTopY + buttonHeight + 10,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.25),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _remainingCooldown == Duration.zero
                          ? Icons.stars
                          : Icons.timer,
                      color: const Color(0xFFFFD54F),
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isLoadingCooldown
                          ? 'CHECKING CLOUD STATUS...'
                          : (_remainingCooldown == Duration.zero
                              ? '1 FREE SPIN AVAILABLE'
                              : 'NEXT FREE SPIN IN ${_formatDuration(_remainingCooldown)}'),
                      style: GoogleFonts.lilitaOne(
                        color: const Color(0xFFFFE082),
                        fontSize: 12,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    // Back Button
                    GestureDetector(
                      onTap: () {
                        if (!_isSpinning) {
                          Navigator.maybePop(context, coins);
                        }
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0x73000000),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24, width: 0.8),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const Spacer(),

                    ValueListenableBuilder<int>(
                      valueListenable: CoinManager.coinsNotifier,
                      builder: (context, currentCoins, _) {
                        return _buildBalanceCapsule(
                          iconPath: 'assets/images/spincoin.png',
                          amount: '$currentCoins',
                          isNote: false,
                        );
                      },
                    ),

                    const SizedBox(width: 8),

                    _buildBalanceCapsule(
                      iconPath: 'assets/images/spinnote.png',
                      amount: '$notes',
                      isNote: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 1,
        onTap: (index) {
          if (_isSpinning) return;
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => TournamentScreen(initialCoins: CoinManager.coins)),
            );
          } else if (index == 1) {
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => InventoryScreen(initialCoins: CoinManager.coins)),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => LeaderboardRankedScreen(userCoins: CoinManager.coins),
              ),
            );
          } else {
            Navigator.maybePop(context, CoinManager.coins);
          }
        },
      ),
    ),
  );
  }

  Widget _buildBalanceCapsule({
    required String iconPath,
    required String amount,
    required bool isNote,
  }) {
    return Container(
      height: 32,
      padding: const EdgeInsets.only(left: 6, right: 10),
      decoration: BoxDecoration(
        color: const Color(0x80000000),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            iconPath,
            width: isNote ? 22 : 20,
            height: isNote ? 14 : 20,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 6),
          Text(
            amount,
            style: GoogleFonts.lilitaOne(
              color: Colors.white,
              fontSize: 14,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpinButton() {
    final bool isCoolingDown = _remainingCooldown > Duration.zero;

    return GestureDetector(
      onTapDown: (_) {
        if (!_isSpinning && !isCoolingDown) {
          setState(() => _isButtonPressed = true);
        }
      },
      onTapUp: (_) {
        if (!_isSpinning) {
          if (_isButtonPressed) {
            setState(() => _isButtonPressed = false);
          }
          _startSpin();
        }
      },
      onTapCancel: () {
        if (_isButtonPressed) {
          setState(() => _isButtonPressed = false);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        margin: EdgeInsets.only(
          top: _isButtonPressed ? 4.0 : 0.0,
          bottom: _isButtonPressed ? 0.0 : 4.0,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: isCoolingDown
                  ? const Color(0xFF1F2937)
                  : const Color(0xFF104E1D),
              offset: Offset(0, _isButtonPressed ? 1.0 : 4.5),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              offset: const Offset(0, 6),
              blurRadius: 8,
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isCoolingDown
                  ? const Color(0xFF374151)
                  : const Color(0xFF135022),
              width: 2.4,
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isCoolingDown
                  ? const [
                      Color(0xFF6B7280),
                      Color(0xFF4B5563),
                      Color(0xFF374151),
                    ]
                  : (_isSpinning
                      ? const [Color(0xFF34C759)]
                      : const [
                          Color(0xFF4EE374),
                          Color(0xFF28C754),
                          Color(0xFF1BA640),
                        ]),
            ),
          ),
          child: Center(
            child: Text(
              _isLoadingCooldown
                  ? 'SYNCING...'
                  : (_isSpinning
                      ? 'SPINNING...'
                      : (isCoolingDown
                          ? 'COOLDOWN ${_formatDuration(_remainingCooldown)}'
                          : 'SPIN & WIN')),
              style: GoogleFonts.lilitaOne(
                color: Colors.white,
                fontSize: isCoolingDown ? 15 : 21,
                letterSpacing: 1.1,
                shadows: [
                  Shadow(
                    color: isCoolingDown
                        ? const Color(0xFF111827)
                        : const Color(0xFF0F431B),
                    offset: const Offset(0, 2),
                    blurRadius: 1,
                  ),
                  const Shadow(
                    color: Colors.black54,
                    offset: Offset(0, 1.5),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

  
class _WheelSlicesPainter extends CustomPainter {
  final List<WheelPrize> prizes;
  final double radius;

  _WheelSlicesPainter({required this.prizes, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final count = prizes.length;
    final sweepAngle = (2 * math.pi) / count; // 30 degrees

    final rect = Rect.fromCircle(center: center, radius: radius);


    final baseStartAngle = (math.pi / 2) - (sweepAngle / 2);

    final dividerPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < count; i++) {
      final startAngle = baseStartAngle - (i * sweepAngle);

      final slicePaint = Paint()
        ..color = prizes[i].sliceColor
        ..style = PaintingStyle.fill;

      canvas.drawArc(rect, startAngle, sweepAngle, true, slicePaint);

      final rayAngle = startAngle;
      final edgePoint = Offset(
        center.dx + radius * math.cos(rayAngle),
        center.dy + radius * math.sin(rayAngle),
      );
      canvas.drawLine(center, edgePoint, dividerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WheelSlicesPainter oldDelegate) => false;
}

class _WheelBezelPainter extends CustomPainter {
  final double radius;
  final double bulbPhase;
  final bool isSpinning;

  _WheelBezelPainter({
    required this.radius,
    required this.bulbPhase,
    required this.isSpinning,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const double rimThickness = 34.0;

    // 1. Outer Blue Bezel Ring
    final rimRect = Rect.fromCircle(center: center, radius: radius);
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimThickness
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6B8EFF), Color(0xFF5072EA), Color(0xFF3857CC)],
      ).createShader(rimRect);

    canvas.drawCircle(center, radius - rimThickness / 2, rimPaint);


    final outerLinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFF2C47AD);
    canvas.drawCircle(center, radius, outerLinePaint);

    final innerLinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..color = const Color(0xFFE2E8F0);
    canvas.drawCircle(center, radius - rimThickness, innerLinePaint);


    const int bulbCount = 16;
    final double bulbRadiusOnRim = radius - rimThickness / 2;
    const double bulbDotRadius = 7.0;

    for (int k = 0; k < bulbCount; k++) {
      final double bulbAngle =
          (math.pi / bulbCount) + (k * 2 * math.pi / bulbCount);
      final double bx = center.dx + bulbRadiusOnRim * math.cos(bulbAngle);
      final double by = center.dy + bulbRadiusOnRim * math.sin(bulbAngle);
      final bulbCenter = Offset(bx, by);

      final double normalizedIdx = k / bulbCount;
      final double diff = (bulbPhase - normalizedIdx).abs();
      final bool isLit = isSpinning
          ? (diff < 0.12 || diff > 0.88)
          : (k % 2 == (bulbPhase > 0.5 ? 0 : 1));

      if (isLit) {
        final glowPaint = Paint()
          ..color = const Color(0xFFFFE082).withOpacity(0.65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawCircle(bulbCenter, bulbDotRadius + 2.5, glowPaint);
      }

      final bulbGradient = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        radius: 0.85,
        colors: isLit
            ? const [
                Color(0xFFFFFFFF),
                Color(0xFFFFEA79),
                Color(0xFFFFB300),
                Color(0xFFE65100),
              ]
            : const [
                Color(0xFFFFF9C4),
                Color(0xFFFFD54F),
                Color(0xFFFFA000),
                Color(0xFF8D4B00),
              ],
      );

      final bulbPaint = Paint()
        ..shader = bulbGradient.createShader(
          Rect.fromCircle(center: bulbCenter, radius: bulbDotRadius),
        );

      canvas.drawCircle(bulbCenter, bulbDotRadius, bulbPaint);

      final bulbBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFF6D3B00).withOpacity(0.7);
      canvas.drawCircle(bulbCenter, bulbDotRadius, bulbBorderPaint);
    }

    const double outerHubRadius = 30.0;
    const double innerHubRadius = 18.0;

    final hubShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(center, outerHubRadius + 1, hubShadowPaint);

    final hubOuterPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.2, -0.2),
        colors: [Color(0xFF5D7CEE), Color(0xFF3855C6), Color(0xFF1E3593)],
      ).createShader(Rect.fromCircle(center: center, radius: outerHubRadius));
    canvas.drawCircle(center, outerHubRadius, hubOuterPaint);

    // Hub rim border
    final hubBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0xFFCBD5E1);
    canvas.drawCircle(center, outerHubRadius, hubBorderPaint);

    final innerHubPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.35),
        colors: [
          Color(0xFFFFFDE7),
          Color(0xFFFFD54F),
          Color(0xFFFFA000),
          Color(0xFFD84315),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: innerHubRadius));
    canvas.drawCircle(center, innerHubRadius, innerHubPaint);
  }

  @override
  bool shouldRepaint(covariant _WheelBezelPainter oldDelegate) =>
      oldDelegate.bulbPhase != bulbPhase ||
      oldDelegate.isSpinning != isSpinning;
}


class _YellowPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Drop shadow
    final shadowPath = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w, h * 0.88)
      ..quadraticBezierTo(w * 0.5, h * 1.05, 0, h * 0.88)
      ..close();

    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.42)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);
    canvas.save();
    canvas.translate(0, 3.5);
    canvas.drawPath(shadowPath, shadowPaint);
    canvas.restore();

    final path = Path()
      ..moveTo(w * 0.5, 2.0) // apex top
      ..cubicTo(w * 0.72, h * 0.45, w * 0.94, h * 0.72, w * 0.96, h * 0.84)
      ..quadraticBezierTo(w * 0.98, h * 0.96, w * 0.88, h * 0.98)
      ..quadraticBezierTo(w * 0.5, h * 1.04, w * 0.12, h * 0.98)
      ..quadraticBezierTo(w * 0.02, h * 0.96, w * 0.04, h * 0.84)
      ..cubicTo(w * 0.06, h * 0.72, w * 0.28, h * 0.45, w * 0.5, 2.0)
      ..close();

    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFFEA79),
          Color(0xFFFFCA28),
          Color(0xFFFFA000),
          Color(0xFFE65100),
        ],
        stops: [0.0, 0.35, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(path, bodyPaint);

    final highlightPath = Path()
      ..moveTo(w * 0.5, 3.0)
      ..lineTo(w * 0.76, h * 0.52)
      ..quadraticBezierTo(w * 0.5, h * 0.62, w * 0.24, h * 0.52)
      ..close();

    final highlightPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withOpacity(0.65), Colors.white.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.65));

    canvas.drawPath(highlightPath, highlightPaint);

    // Outer Stroke Border
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0xFFBF6000);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


class _RewardCelebrationDialog extends StatefulWidget {
  final WheelPrize prize;
  final VoidCallback onClaim;

  const _RewardCelebrationDialog({required this.prize, required this.onClaim});

  @override
  State<_RewardCelebrationDialog> createState() =>
      _RewardCelebrationDialogState();
}

class _RewardCelebrationDialogState extends State<_RewardCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotateController;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCoin = widget.prize.type == PrizeType.coin;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 310,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2C3550), Color(0xFF1E2436), Color(0xFF141824)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD54F), width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.75),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: const Color(0xFFFFD54F).withOpacity(0.25),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Text(
                'CONGRATULATIONS!',
                style: GoogleFonts.lilitaOne(
                  fontSize: 24,
                  letterSpacing: 1.0,
                  color: const Color(0xFFFFD54F),
                  shadows: const [
                    Shadow(
                      color: Colors.black,
                      offset: Offset(0, 2),
                      blurRadius: 3,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'YOU WON',
                style: GoogleFonts.lilitaOne(
                  fontSize: 14,
                  letterSpacing: 1.2,
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RotationTransition(
                      turns: _rotateController,
                      child: Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFFFFD54F).withOpacity(0.35),
                              const Color(0xFFFFD54F).withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Image.asset(
                      widget.prize.imagePath,
                      width: isCoin ? 92 : 110,
                      height: isCoin ? 92 : 70,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Text(
                '+${widget.prize.amount} ${isCoin ? 'COINS' : 'TICKETS'}',
                style: GoogleFonts.lilitaOne(
                  fontSize: 26,
                  color: isCoin
                      ? const Color(0xFFFFE082)
                      : const Color(0xFF6EE7B7),
                  letterSpacing: 1.0,
                  shadows: const [
                    Shadow(
                      color: Colors.black87,
                      offset: Offset(0, 2.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              GestureDetector(
                onTap: widget.onClaim,
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF104E1D),
                        offset: const Offset(0, 3.5),
                        blurRadius: 0,
                      ),
                    ],
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF4EE374),
                        Color(0xFF28C754),
                        Color(0xFF1BA640),
                      ],
                    ),
                    border: Border.all(
                      color: const Color(0xFF135022),
                      width: 2.0,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'CLAIM REWARD',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 18,
                        letterSpacing: 1.0,
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                            color: Color(0xFF0F431B),
                            offset: Offset(0, 1.5),
                            blurRadius: 1,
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
      ),
    );
  }
}
