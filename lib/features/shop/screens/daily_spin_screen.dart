import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/ticket_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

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
  final int? initialCoins;
  final int? initialNotes;

  const DailySpinScreen({
    super.key,
    this.initialCoins,
    this.initialNotes,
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
      sliceColor: Color(0xFFF0527D),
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
      sliceColor: Color(0xFFF0527D),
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
      sliceColor: Color(0xFFF0527D),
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
      sliceColor: Color(0xFFF0527D),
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
      sliceColor: Color(0xFFF0527D),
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
      sliceColor: Color(0xFFF0527D),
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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    coins = widget.initialCoins ?? CoinManager.coins;
    notes = widget.initialNotes ?? TicketManager.tickets;

    CoinManager.coinsNotifier.addListener(_onBalancesChanged);
    TicketManager.ticketsNotifier.addListener(_onBalancesChanged);
    TicketManager.loadFromFirestore();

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

  void _onBalancesChanged() {
    if (mounted) {
      setState(() {
        coins = CoinManager.coins;
        notes = TicketManager.tickets;
      });
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    CoinManager.coinsNotifier.removeListener(_onBalancesChanged);
    TicketManager.ticketsNotifier.removeListener(_onBalancesChanged);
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
        final timestamp = data['lastSpinTimestamp'] as Timestamp?;
        if (timestamp != null) {
          final lastSpinTime = timestamp.toDate();
          final diff = DateTime.now().difference(lastSpinTime);
          const cooldownDuration = Duration(hours: 24);

          if (diff < cooldownDuration) {
            _remainingCooldown = cooldownDuration - diff;
            _startCooldownTimer();
          } else {
            _remainingCooldown = Duration.zero;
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
        if (modAngle < 0.28) {
          _pointerDeflection = -math.sin(modAngle / 0.28 * math.pi) * 0.12;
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
            style: GoogleFonts.lilitaOne(color: Colors.white, fontSize: 16),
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
          onClaim: () async {
            Navigator.pop(context);
            if (prize.type == PrizeType.coin) {
              await CoinManager.addCoins(prize.value);
            } else {
              await TicketManager.addTickets(prize.value);
            }
            if (mounted) {
              setState(() {
                coins = CoinManager.coins;
                notes = TicketManager.tickets;
              });
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Image.asset(
                        prize.imagePath,
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '+${prize.amount} ${prize.type == PrizeType.coin ? 'Coins' : 'Tickets'} added to your balance!',
                        style: GoogleFonts.lilitaOne(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  backgroundColor: const Color(0xFF1B5E20),
                  duration: const Duration(milliseconds: 1800),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }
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
    return PopScope(
      canPop: !_isSpinning,
      child: Scaffold(
        extendBody: false,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final double availableWidth = constraints.maxWidth;

            // Proportional scale matching Figma design artboard (393px width)
            final double scale = availableWidth / 393.0;

            final double wheelRadius = 330.0 * scale;
            final double wheelCenterX = availableWidth / 2;
            const double wheelCenterY = 0.0;

            // Vector (20).png (half blue border) dimensions
            final double blueBorderHeight = 331.0 * scale;
            final double wheelBottomRimY = blueBorderHeight;

            // Pointer (Fortune spin (1).png) positioned over 6 o'clock rim pointing UP
            // Exact size requested: w106.4 h120.17
            final double pointerWidth = 106.4 * scale;
            final double pointerHeight = 120.17 * scale;
            // Pointer tip reaches into the active prize slice, base rests over the blue rim
            final double pointerTopY = wheelBottomRimY - 100.0 * scale;

            // Green "SPIN & WIN" button positioned right below the pointer using green.png bgimage
            final double buttonWidth = (availableWidth * 0.58).clamp(210.0, 240.0);
            final double buttonHeight = buttonWidth * (70.0 / 273.0);
            final double buttonTopY = pointerTopY + pointerHeight + 14.0 * scale;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Background game board (assets/images/bgimage.png)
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

                // 1. Rotating Wheel Slices & Content (Behind blue border)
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

                          // Slice 0 points to 6 o'clock, others rotate around center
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
                                    // Spacing from top hub
                                    SizedBox(height: 102.0 * scale),

                                    // Amount Text (Font size 26 with crisp black outline)
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Text(
                                          prize.amount,
                                          maxLines: 1,
                                          style: GoogleFonts.lilitaOne(
                                            fontSize: 26.0 * scale,
                                            foreground: Paint()
                                              ..style = PaintingStyle.stroke
                                              ..strokeWidth = 3.2 * scale
                                              ..color = const Color(0xFF1E293B),
                                          ),
                                        ),
                                        Text(
                                          prize.amount,
                                          maxLines: 1,
                                          style: GoogleFonts.lilitaOne(
                                            fontSize: 26.0 * scale,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),

                                    SizedBox(height: 18.0 * scale),

                                    // Coin: width 65, height 62; Ticket: width 79, height 39 (oriented vertically along ray)
                                    prize.type == PrizeType.coin
                                        ? Container(
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Color(0x40000000),
                                                  offset: Offset(1, 4),
                                                  blurRadius: 7,
                                                ),
                                              ],
                                            ),
                                            child: Image.asset(
                                              prize.imagePath,
                                              width: 65.0 * scale,
                                              height: 62.0 * scale,
                                              fit: BoxFit.contain,
                                            ),
                                          )
                                        : Container(
                                            decoration: BoxDecoration(
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0x30000000),
                                                  offset: Offset(1 * scale, 3 * scale),
                                                  blurRadius: 5 * scale,
                                                ),
                                              ],
                                            ),
                                            child: RotatedBox(
                                              quarterTurns: 1,
                                              child: Image.asset(
                                                prize.imagePath,
                                                width: 79.0 * scale,
                                                height: 39.0 * scale,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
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

                // 2. Fixed Half Blue Border Overlay (Vector (20).png from folder)
                Positioned(
                  left: 0,
                  top: 0,
                  width: availableWidth,
                  height: blueBorderHeight,
                  child: IgnorePointer(
                    child: Image.asset(
                      'assets/images/Vector (20).png',
                      width: availableWidth,
                      height: blueBorderHeight,
                      fit: BoxFit.fill,
                    ),
                  ),
                ),

                // 3. Glowing Dots / Bulbs on the Blue Rim (Matching Figma Image 1 properties)
                Positioned(
                  left: 0,
                  top: 0,
                  width: availableWidth,
                  height: blueBorderHeight,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _bulbController,
                      builder: (context, child) {
                        return CustomPaint(
                          size: Size(availableWidth, blueBorderHeight),
                          painter: _BulbDotsPainter(
                            scale: scale,
                            pulse: _bulbController.value,
                            isSpinning: _isSpinning,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // 4. Center Hub at the Top Edge
                Positioned(
                  left: wheelCenterX - 34.0 * scale,
                  top: -6.0 * scale,
                  width: 68.0 * scale,
                  height: 68.0 * scale,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _CenterHubPainter(),
                    ),
                  ),
                ),

                // 5. Pointer Indicator (Fortune spin (1).png pointing UP)
                Positioned(
                  left: wheelCenterX - pointerWidth / 2,
                  top: pointerTopY,
                  width: pointerWidth,
                  height: pointerHeight,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: _pointerDeflection,
                      alignment: Alignment.bottomCenter,
                      child: Image.asset(
                        'assets/images/Fortune spin (1).png',
                        width: pointerWidth,
                        height: pointerHeight,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                // 6. Spin CTA Button ("SPIN & WIN" directly below the pointer)
                Positioned(
                  left: wheelCenterX - buttonWidth / 2,
                  top: buttonTopY,
                  width: buttonWidth,
                  height: buttonHeight,
                  child: _buildSpinButton(),
                ),

                // 7. Top-Left Back Button for clean navigation
                Positioned(
                  left: 16,
                  top: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: GameCircleBackButton(
                        onTap: () {
                          if (!_isSpinning) {
                            Navigator.maybePop(context, coins);
                          }
                        },
                      ),
                    ),
                  ),
                ),

                // 8. Top-Right Live Balances (Coins & Tickets)
                Positioned(
                  right: 16,
                  top: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0E1626),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(
                            color: const Color(0xFFFFD54F),
                            width: 1.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black45,
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Coins
                            Image.asset(
                              'assets/images/coin.png',
                              width: 22,
                              height: 22,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 5),
                            ValueListenableBuilder<int>(
                              valueListenable: CoinManager.coinsNotifier,
                              builder: (context, currentCoins, _) {
                                return Text(
                                  '$currentCoins',
                                  style: GoogleFonts.lilitaOne(
                                    color: const Color(0xFFFFE082),
                                    fontSize: 15,
                                    letterSpacing: 0.5,
                                  ),
                                );
                              },
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              width: 1.2,
                              height: 18,
                              color: Colors.white24,
                            ),
                            // Tickets
                            Image.asset(
                              'assets/images/spinnote.png',
                              width: 24,
                              height: 18,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 5),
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
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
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
      child: AnimatedScale(
        scale: _isButtonPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(
                isCoolingDown
                    ? 'assets/images/red.png'
                    : 'assets/images/green.png',
              ),
              fit: BoxFit.fill,
            ),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.only(bottom: 4.0),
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
              fontSize: isCoolingDown ? 15 : 22,
              letterSpacing: 1.2,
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

    // Slice 0 center is at 6 o'clock (math.pi / 2)
    final baseStartAngle = (math.pi / 2) - (sweepAngle / 2);

    for (int i = 0; i < count; i++) {
      final startAngle = baseStartAngle - (i * sweepAngle);

      final slicePaint = Paint()
        ..color = prizes[i].sliceColor
        ..style = PaintingStyle.fill;

      canvas.drawArc(rect, startAngle, sweepAngle, true, slicePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WheelSlicesPainter oldDelegate) => false;
}

class _BulbDotsPainter extends CustomPainter {
  final double scale;
  final double pulse;
  final bool isSpinning;

  _BulbDotsPainter({
    required this.scale,
    required this.pulse,
    required this.isSpinning,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 2 prominent bulb dots on the blue rim matching Figma (Image 1 & Image 4)
    final List<Offset> bulbCenters = [
      Offset(57.7 * scale, 262.3 * scale),
      Offset((393.0 - 57.7) * scale, 262.3 * scale),
    ];

    final double glowRadius = 45.0 * scale;
    final double sphereRadius = 13.5 * scale;

    for (int i = 0; i < bulbCenters.length; i++) {
      final center = bulbCenters[i];

      // Outer glow with RadialGradient matching Figma layer Vector (#FFB5C9)
      final double glowOpacity = (0.55 + 0.35 * math.sin((pulse * 2 * math.pi) + i * math.pi)).clamp(0.2, 0.9);

      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFB5C9).withOpacity(glowOpacity),
            const Color(0xFFCD91A2).withOpacity(glowOpacity * 0.75),
            const Color(0xFF8F6671).withOpacity(glowOpacity * 0.45),
            const Color(0xFF5C4148).withOpacity(glowOpacity * 0.2),
            Colors.transparent,
          ],
          stops: const [0.0, 0.35, 0.65, 0.85, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));

      canvas.drawCircle(center, glowRadius, glowPaint);

      // Inner Golden 3D Spherical Bulb
      final bulbSpherePaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.85,
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFFFEA79),
            Color(0xFFFFB300),
            Color(0xFFE65100),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: sphereRadius));

      canvas.drawCircle(center, sphereRadius, bulbSpherePaint);

      // Bulb subtle border
      final bulbBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * scale
        ..color = const Color(0xFF8D4B00).withOpacity(0.65);
      canvas.drawCircle(center, sphereRadius, bulbBorderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BulbDotsPainter oldDelegate) =>
      oldDelegate.pulse != pulse || oldDelegate.isSpinning != isSpinning;
}

class _CenterHubPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final innerRadius = outerRadius * 0.6;

    // Outer Blue Ring
    final hubOuterPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.2, -0.2),
        colors: [Color(0xFF6B8EFF), Color(0xFF5072EA), Color(0xFF2C47AD)],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius));
    canvas.drawCircle(center, outerRadius, hubOuterPaint);

    // Inner Golden Center
    final innerHubPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.35),
        colors: [
          Color(0xFFFFFDE7),
          Color(0xFFFFD54F),
          Color(0xFFFFA000),
          Color(0xFFD84315),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: innerRadius));
    canvas.drawCircle(center, innerRadius, innerHubPaint);
  }

  @override
  bool shouldRepaint(covariant _CenterHubPainter oldDelegate) => false;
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
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF104E1D),
                        offset: Offset(0, 3.5),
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
