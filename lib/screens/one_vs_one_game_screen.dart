import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/win_loss_screen.dart';
import 'package:puckarena/services/user_manager.dart';

typedef PlayOnline1vs1GameScreen = OneVsOneGameScreen;
typedef OneVsOnePlayOnlineScreen = OneVsOneGameScreen;

class Puck {
  Offset pos;
  Offset vel = Offset.zero;
  final bool isPlayer;

  Puck(this.pos, this.isPlayer);
}

class OneVsOneGameScreen extends StatefulWidget {
  final String? roomCode;
  final int entryFee;
  final String player1Name;
  final String player2Name;
  final Uint8List? player1Image;
  final int roundNumber;
  final bool showTutorialHint;


  final bool vsBot;

  final bool? isHost;

  const OneVsOneGameScreen({
    super.key,
    this.roomCode,
    this.entryFee = 100,
    this.player1Name = 'JOHN_SNOW',
    this.player2Name = 'QUESTANURIA',
    this.player1Image,
    this.roundNumber = 1,
    this.showTutorialHint = false,
    this.vsBot = false,
    this.isHost,
  });

  @override
  State<OneVsOneGameScreen> createState() => _OneVsOneGameScreenState();
}

class _OneVsOneGameScreenState extends State<OneVsOneGameScreen>
    with SingleTickerProviderStateMixin {
  final List<Puck> pucks = [];
  final Random random = Random();

  Puck? selectedPuck;
  Offset? dragStart;
  Offset? dragCurrent;
  Offset? puckBasePos;
  int _lastPanEndMs =
  0;

  double boardW = 310;
  double boardH = 620;

  int round = 1;
  int secondsLeft = 90;
  int ticks = 0;
  double rubberBandWobble =
  0.0;
  bool gameOver = false;

  late AnimationController loop;
  Timer? clockTimer;
  Timer? aiTimer;

  StreamSubscription<DatabaseEvent>? _shotsSubscription;
  StreamSubscription<DatabaseEvent>? _syncSubscription;
  StreamSubscription<DatabaseEvent>? _gameOverSubscription;
  Timer? _hostSyncTimer;
  Timer? _botBackfillTimer;
  late final String _myUid;
  bool _isOnlineMatch = false;

  int _lastNetShotMs = 0;
  static const int _botBackfillAfterMs = 8000;


  String get _matchPath => 'matches/${widget.roomCode}/round_$round';


  static const int _minTicksBeforeResult = 120;

  double get left => boardW * 0.10;
  double get right => boardW * 0.90;
  double get top => boardH * 0.05;
  double get bottom => boardH * 0.95;
  double get midY => boardH / 2;
  double get puckRadius => boardW * 0.0625;
  double get barThickness =>
      boardW * 0.082;

  @override
  void initState() {
    super.initState();
    round = widget.roundNumber < 1 ? 1 : widget.roundNumber;
    _myUid = UserManager.uid.isNotEmpty
        ? UserManager.uid
        : 'player_${DateTime.now().millisecondsSinceEpoch}';

    _isOnlineMatch =
        !widget.vsBot &&
            widget.roomCode != null &&
            widget.roomCode!.isNotEmpty &&
            !widget.roomCode!.startsWith('bot_');

    debugPrint(
      'OneVsOne: roomCode=${widget.roomCode} vsBot=${widget.vsBot} '
          'online=$_isOnlineMatch',
    );

    _lastNetShotMs = DateTime.now().millisecondsSinceEpoch;

    startMatch();
    if (_isOnlineMatch) {
      _initNetworkMultiplayer();
    }

    loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(updatePhysics);
    loop.repeat();
  }

  @override
  void dispose() {
    _shotsSubscription?.cancel();
    _syncSubscription?.cancel();
    _gameOverSubscription?.cancel();
    _hostSyncTimer?.cancel();
    _botBackfillTimer?.cancel();
    loop.dispose();
    clockTimer?.cancel();
    aiTimer?.cancel();
    super.dispose();
  }

  Future<void> _initNetworkMultiplayer() async {
    final matchRef = FirebaseDatabase.instance.ref(_matchPath);

    _shotsSubscription = matchRef.child('shots').onChildAdded.listen((event) {
      if (!mounted || gameOver) return;
      final val = event.snapshot.value;
      if (val is! Map) return;

      final senderUid = val['senderUid']?.toString();
      if (senderUid == _myUid) return; // Ignore our own shots

      _lastNetShotMs = DateTime.now().millisecondsSinceEpoch;

      final double nx = (val['nx'] as num?)?.toDouble() ?? 0.5;
      final double ny = (val['ny'] as num?)?.toDouble() ?? 0.2;
      final double nvx = (val['nvx'] as num?)?.toDouble() ?? 0.0;
      final double nvy = (val['nvy'] as num?)?.toDouble() ?? 0.0;
      final int idx = (val['idx'] as num?)?.toInt() ?? -1;

      final targetPos = Offset(nx * boardW, (1.0 - ny) * boardH);
      final targetVel = Offset(nvx * boardW, -nvy * boardH);


      Puck? bestPuck;
      final mirrored = idx ^ 1;
      if (idx >= 0 && mirrored >= 0 && mirrored < pucks.length) {
        bestPuck = pucks[mirrored];
      } else {

        double minDist = double.infinity;
        for (final p in pucks) {
          if (!p.isPlayer && p.pos.dy < midY + 40) {
            final d = (p.pos - targetPos).distance;
            if (d < minDist) {
              minDist = d;
              bestPuck = p;
            }
          }
        }
      }

      if (bestPuck != null) {
        bestPuck.pos = targetPos;
        bestPuck.vel = targetVel;
        HapticFeedback.lightImpact();
      }
    });


    final nameGuess =
        widget.player1Name == UserManager.username ||
            widget.player1Name == 'JOHN_SNOW';
    bool isHost = nameGuess;
    if (widget.isHost != null) {
      isHost = widget.isHost!;
    } else {
      try {
        final snap = await FirebaseDatabase.instance
            .ref('matches/${widget.roomCode}/player1Id')
            .get();
        if (snap.exists && snap.value != null) {
          isHost = snap.value.toString() == _myUid;
        }
      } catch (e) {
        debugPrint('Could not read player1Id: $e');
      }
    }
    if (!mounted) return;
    debugPrint('OneVsOne: isHost=$isHost');

    if (isHost) {
      _hostSyncTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
        if (!mounted || gameOver) return;
        final list = pucks
            .map(
              (p) => {
            'x': p.pos.dx / boardW,
            'y': p.pos.dy / boardH,
            'vx': p.vel.dx / boardW,
            'vy': p.vel.dy / boardH,
          },
        )
            .toList();

        matchRef.child('puck_sync').set({
          'pucks': list,
          'timestamp': ServerValue.timestamp,
        });
      });
    } else {
      _syncSubscription = matchRef.child('puck_sync').onValue.listen((event) {
        if (!mounted || gameOver) return;
        final val = event.snapshot.value;
        if (val is! Map || val['pucks'] == null) return;
        final rawList = val['pucks'];
        if (rawList is! List) return;

        for (int i = 0; i < rawList.length && i < pucks.length; i++) {
          final pMap = rawList[i];
          if (pMap is Map) {
            final double rx = (pMap['x'] as num?)?.toDouble() ?? 0.5;
            final double ry = (pMap['y'] as num?)?.toDouble() ?? 0.5;
            final target = Offset(rx * boardW, (1.0 - ry) * boardH);
            final mine = (i ^ 1) < pucks.length ? pucks[i ^ 1] : null;
            if (mine != null &&
                mine != selectedPuck &&
                (mine.pos - target).distance > 18) {
              mine.pos = target;
            }
          }
        }
      });
    }

    _gameOverSubscription = matchRef.child('game_over').onValue.listen((event) {
      if (!mounted || gameOver) return;
      if (ticks < _minTicksBeforeResult) return;
      final res = _resultFromRecord(event.snapshot.value);
      if (res != null) {
        endGame(res, fromNetwork: true);
      }
    });

    _botBackfillTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || gameOver) return;
      if (ticks < _minTicksBeforeResult) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastNetShotMs > _botBackfillAfterMs) {
        opponentShoot();
        _lastNetShotMs = now - (_botBackfillAfterMs - 3000);
      }
    });
  }

  void _sendShotEvent(Puck p) {
    try {
      final matchRef = FirebaseDatabase.instance.ref('$_matchPath/shots');
      matchRef.push().set({
        'senderUid': _myUid,
        'idx': pucks.indexOf(p),
        'nx': p.pos.dx / boardW,
        'ny': p.pos.dy / boardH,
        'nvx': p.vel.dx / boardW,
        'nvy': p.vel.dy / boardH,
        'timestamp': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('Error sending shot event to Firebase: $e');
    }
  }

  void startMatch() {
    gameOver = false;
    secondsLeft = 90;
    ticks = 0;
    selectedPuck = null;
    dragStart = null;
    dragCurrent = null;
    puckBasePos = null;
    placePucks();

    clockTimer?.cancel();
    clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (gameOver) return;
      setState(() => secondsLeft--);
      if (secondsLeft <= 0) {
        final mine = countMine();
        final theirs = countTheirs();
        endGame(mine < theirs ? 'win' : (mine > theirs ? 'lose' : 'draw'));
      }
    });

    if (!_isOnlineMatch) {
      aiTimer?.cancel();
      _scheduleOpponentShoot();
    }
  }

  void placePucks() {
    pucks.clear();
    final xs = [0.22, 0.36, 0.50, 0.64, 0.78];
    for (final x in xs) {
      pucks.add(Puck(Offset(boardW * x, boardH * 0.82), true));
      pucks.add(Puck(Offset(boardW * x, boardH * 0.18), false));
    }
  }

  int countMine() => pucks.where((p) => p.pos.dy > midY).length;
  int countTheirs() => pucks.where((p) => p.pos.dy <= midY).length;

  List<Rect> getBars() {
    final playW = right - left;
    final y1 = midY - barThickness / 2;
    final y2 = midY + barThickness / 2;

    switch ((round - 1) % 4) {
      case 0:
        return [
          Rect.fromLTRB(left, y1, left + playW * 0.32, y2),
          Rect.fromLTRB(right - playW * 0.32, y1, right, y2),
        ];
      case 1:
        return [Rect.fromLTRB(left, y1, left + playW * 0.65, y2)];
      case 2:
        final centerX = left + playW * (0.5 + 0.20 * sin(ticks * 0.03));
        final halfW = playW * 0.18;
        return [Rect.fromLTRB(centerX - halfW, y1, centerX + halfW, y2)];
      default:
        final armH = boardH * 0.065;
        return [
          Rect.fromLTRB(
            left,
            midY - armH,
            left + playW * 0.31,
            midY - armH + barThickness,
          ),
          Rect.fromLTRB(
            right - playW * 0.31,
            midY - armH,
            right,
            midY - armH + barThickness,
          ),
          Rect.fromLTRB(
            left,
            midY + armH - barThickness,
            left + playW * 0.31,
            midY + armH,
          ),
          Rect.fromLTRB(
            right - playW * 0.31,
            midY + armH - barThickness,
            right,
            midY + armH,
          ),
        ];
    }
  }

  double gapX() {
    final playW = right - left;
    switch ((round - 1) % 4) {
      case 0:
      case 3:
        return boardW / 2;
      case 1:
        return left + playW * 0.85;
      default:
        final block = getBars().first;
        return block.center.dx > boardW / 2
            ? left + playW * 0.15
            : right - playW * 0.15;
    }
  }

  void updatePhysics() {
    if (gameOver) return;
    ticks++;

    if (rubberBandWobble > 0.001) {
      rubberBandWobble *= 0.88;
      if (rubberBandWobble < 0.01) rubberBandWobble = 0.0;
    }

    final r = puckRadius;
    final bars = getBars();

    for (final p in pucks) {
      if (p == selectedPuck) continue;

      p.vel = p.vel * 0.982;
      if (p.vel.distance < 0.2) p.vel = Offset.zero;
      p.pos += p.vel;

      if (p.pos.dx - r < left) {
        p.pos = Offset(left + r, p.pos.dy);
        p.vel = Offset(-p.vel.dx * 0.8, p.vel.dy);
      }
      if (p.pos.dx + r > right) {
        p.pos = Offset(right - r, p.pos.dy);
        p.vel = Offset(-p.vel.dx * 0.8, p.vel.dy);
      }
      if (p.pos.dy - r < top) {
        p.pos = Offset(p.pos.dx, top + r);
        p.vel = Offset(p.vel.dx, -p.vel.dy * 0.8);
      }
      if (p.pos.dy + r > bottom) {
        p.pos = Offset(p.pos.dx, bottom - r);
        p.vel = Offset(p.vel.dx, -p.vel.dy * 0.8);
      }

      for (final bar in bars) {
        final closest = Offset(
          p.pos.dx.clamp(bar.left, bar.right),
          p.pos.dy.clamp(bar.top, bar.bottom),
        );
        final diff = p.pos - closest;
        final dist = diff.distance;

        if (dist < r) {
          Offset normal;
          if (dist < 0.001) {
            normal = Offset(0, p.pos.dy < midY ? -1 : 1);
            p.pos = Offset(
              p.pos.dx,
              p.pos.dy < midY ? bar.top - r : bar.bottom + r,
            );
          } else {
            normal = diff / dist;
            p.pos = closest + normal * r;
          }
          final speedIntoBar = p.vel.dx * normal.dx + p.vel.dy * normal.dy;
          if (speedIntoBar < 0) {
            p.vel -= normal * (1.3 * speedIntoBar);
          }
        }
      }
    }

    for (int i = 0; i < pucks.length; i++) {
      for (int j = i + 1; j < pucks.length; j++) {
        final a = pucks[i];
        final b = pucks[j];
        final diff = b.pos - a.pos;
        final dist = diff.distance;

        if (dist < r * 2 && dist > 0.001) {
          final normal = diff / dist;

          final push = (r * 2 - dist) / 2;
          if (a != selectedPuck) a.pos -= normal * push;
          if (b != selectedPuck) b.pos += normal * push;

          final approach =
              (a.vel - b.vel).dx * normal.dx + (a.vel - b.vel).dy * normal.dy;
          if (approach > 0) {
            a.vel -= normal * (approach * 0.85);
            b.vel += normal * (approach * 0.85);
          }
        }
      }
    }

    setState(() {});

    if (ticks > _minTicksBeforeResult) {
      if (countMine() == 0) {
        endGame('win');
      } else if (countTheirs() == 0) {
        endGame('lose');
      }
    }
  }

  void opponentShoot() {
    if (gameOver) return;
    final choices = pucks
        .where((p) => p.pos.dy < midY - 20 && p.vel.distance < 3.0)
        .toList();
    if (choices.isEmpty) return;

    final puck = choices[random.nextInt(choices.length)];

    final double jitter;
    final double minPower;
    final double maxPower;
    final double missChance;

    if (round <= 1) {
      jitter = 55.0;
      minPower = 10.5;
      maxPower = 14.5;
      missChance = 0.40;
    } else if (round <= 3) {
      jitter = 36.0;
      minPower = 12.0;
      maxPower = 16.5;
      missChance = 0.25;
    } else {
      jitter = 22.0;
      minPower = 13.5;
      maxPower = 18.0;
      missChance = 0.15;
    }

    final playW = right - left;
    double targetX = gapX();

    if (random.nextDouble() < missChance) {
      final missOffset =
          (random.nextBool() ? 1 : -1) *
              (playW * 0.22 + random.nextDouble() * 15);
      targetX += missOffset;
    } else {
      targetX += (random.nextDouble() - 0.5) * jitter;
    }

    final target = Offset(
      targetX.clamp(left + puckRadius, right - puckRadius),
      midY,
    );
    final angle = (target - puck.pos).direction;
    final power = minPower + random.nextDouble() * (maxPower - minPower);

    puck.vel = Offset(cos(angle) * power, sin(angle) * power);
  }

  void _scheduleOpponentShoot() {
    if (gameOver) return;

    final int minDelay;
    final int maxDelay;

    if (round <= 1) {
      minDelay = 2400;
      maxDelay = 4000;
    } else if (round <= 3) {
      minDelay = 1800;
      maxDelay = 3000;
    } else {
      minDelay = 1300;
      maxDelay = 2200;
    }

    final delay = minDelay + random.nextInt(maxDelay - minDelay);
    aiTimer?.cancel();
    aiTimer = Timer(Duration(milliseconds: delay), () {
      if (!gameOver && mounted) {
        opponentShoot();
        _scheduleOpponentShoot();
      }
    });
  }

  void onPanDown(DragDownDetails d) {
    if (gameOver) return;


    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastPanEndMs < 280) return;

    Puck? closestPuck;
    double closestDist = double.infinity;

    for (final p in pucks) {
      final isOnMySide = p.pos.dy > midY;
      if (isOnMySide) {
        final dist = (p.pos - d.localPosition).distance;
        if (dist < puckRadius * 4.0 && dist < closestDist) {
          closestDist = dist;
          closestPuck = p;
        }
      }
    }

    if (closestPuck != null) {
      selectedPuck = closestPuck;
      dragStart = d.localPosition;
      dragCurrent = d.localPosition;
      puckBasePos = closestPuck.pos;
      HapticFeedback.selectionClick();
    }
  }

  void onPanUpdate(DragUpdateDetails d) {
    final p = selectedPuck;
    final base = puckBasePos;
    if (p == null || dragStart == null) return;

    dragCurrent = d.localPosition;
    final pull = dragCurrent! - dragStart!;

    if (base != null) {

      final double maxStretch = boardH * 0.22;
      final pullDist = pull.distance;
      final pullDir = pull.direction;
      final effectiveDist = (pullDist * 0.90).clamp(0.0, maxStretch);

      final targetX = base.dx + cos(pullDir) * effectiveDist;
      final targetY = base.dy + sin(pullDir) * effectiveDist;

      p.pos = Offset(
        targetX.clamp(left + puckRadius, right - puckRadius),
        targetY.clamp(
          midY + barThickness / 2 + puckRadius + 6,
          bottom - puckRadius,
        ),
      );
    }
    setState(() {});
  }

  void onPanEnd(DragEndDetails d) {
    final p = selectedPuck;
    final start = dragStart;
    final curr = dragCurrent;
    final base = puckBasePos;

    if (p != null && start != null && curr != null && base != null) {
      final pull = start - curr;
      final stretchDistance = (p.pos - base).distance;


      if (pull.distance > 18 || stretchDistance > 12) {
        final double effectivePull = max(pull.distance, stretchDistance * 1.6);
        final power = (effectivePull * 0.38).clamp(12.0, 32.0);
        double launchAngle = pull.direction;

        if (sin(launchAngle) < -0.2) {
          final targetGapX = gapX();
          final angleToGap = (Offset(targetGapX, midY) - p.pos).direction;
          final angleDiff = (launchAngle - angleToGap).abs();

          if (angleDiff < 0.28) {
            launchAngle = angleToGap * 0.75 + launchAngle * 0.25;
          }
        }

        p.vel = Offset.fromDirection(launchAngle, power);
        rubberBandWobble = 1.0;
        HapticFeedback.heavyImpact();

        if (_isOnlineMatch) {
          _sendShotEvent(p);
        }
      } else {
        p.pos = base;
        p.vel = Offset.zero;
      }
    }

    _lastPanEndMs = DateTime.now().millisecondsSinceEpoch;
    selectedPuck = null;
    dragStart = null;
    dragCurrent = null;
    puckBasePos = null;
    setState(() {});
  }


  void onPanCancel() {
    if (selectedPuck != null && puckBasePos != null) {
      selectedPuck!.pos = puckBasePos!;
      selectedPuck!.vel = Offset.zero;
    }
    _lastPanEndMs = DateTime.now().millisecondsSinceEpoch;
    selectedPuck = null;
    dragStart = null;
    dragCurrent = null;
    puckBasePos = null;
    setState(() {});
  }

  bool _resolving = false;

  String? _resultFromRecord(dynamic val) {
    if (val is! Map) return null;
    if (val['winnerId'] != null) {
      return val['winnerId'].toString() == _myUid ? 'win' : 'lose';
    }
    if (val['loserId'] != null) {
      return val['loserId'].toString() == _myUid ? 'lose' : 'win';
    }
    if (val['draw'] == true) return 'draw';
    return null;
  }

  void endGame(String result, {bool fromNetwork = false}) {
    if (gameOver) return;
    if (_isOnlineMatch && !fromNetwork) {
      _resolveOnlineResult(result);
      return;
    }
    _finishGame(result);
  }

  Future<void> _resolveOnlineResult(String result) async {
    if (_resolving || gameOver) return;
    _resolving = true;
    String finalResult = result;
    try {
      final ref = FirebaseDatabase.instance.ref('$_matchPath/game_over');
      final tx = await ref.runTransaction((current) {
        if (current is Map &&
            (current['winnerId'] != null ||
                current['loserId'] != null ||
                current['draw'] == true)) {
          return Transaction.abort(); // someone already decided this round
        }
        final data = <String, dynamic>{
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        };
        if (result == 'win') {
          data['winnerId'] = _myUid;
        } else if (result == 'lose') {
          data['loserId'] = _myUid;
        } else {
          data['draw'] = true;
        }
        return Transaction.success(data);
      });
      finalResult = _resultFromRecord(tx.snapshot.value) ?? result;
    } catch (e) {
      debugPrint('Error resolving online result: $e');
    }
    if (!mounted) return;
    _finishGame(finalResult);
  }

  void _finishGame(String result) {
    if (gameOver) return;
    gameOver = true;
    clockTimer?.cancel();
    aiTimer?.cancel();
    _hostSyncTimer?.cancel();
    _botBackfillTimer?.cancel();
    loop.stop();

    final won = result == 'win';

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => WinLossScreen(
          isWin: won,
          entryFee: widget.entryFee,
          roundNumber: round,
          player1Name: widget.player1Name,
          player2Name: widget.player2Name,
          player1Image: widget.player1Image,
          roomCode: widget.roomCode,
        ),
      ),
    );
  }

  Widget _buildResultDialog(BuildContext dialogContext, bool won) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 320,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Image.asset(
                won
                    ? 'assets/images/win_card_hd.png'
                    : 'assets/images/lose_card_hd.png',
                width: 320,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    _buildFallbackResultCard(dialogContext, won),
              ),

              Positioned(
                bottom: 10,
                left: 12,
                right: 12,
                height: 50,
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          Navigator.pop(dialogContext); // close dialog
                          Navigator.pop(context); // return to home/lobby
                        },
                        child: const SizedBox.expand(),
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          Navigator.pop(dialogContext);
                          setState(() {
                            if (won) round++; // Next level if won!
                            startMatch();
                          });
                        },
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackResultCard(BuildContext dialogContext, bool won) {
    final rewardCoins = (widget.entryFee * 1.5).round();
    final topName = won ? widget.player1Name : widget.player2Name;
    final topAvatar = won
        ? 'assets/images/player1_avatar.png'
        : 'assets/images/player2_avatar.png';
    final topIsBoy = won;
    final topCoins = won ? '+$rewardCoins' : '+0';

    final botName = won ? widget.player2Name : widget.player1Name;
    final botAvatar = won
        ? 'assets/images/player2_avatar.png'
        : 'assets/images/player1_avatar.png';
    final botIsBoy = !won;
    final botCoins = won ? '+0' : '+$rewardCoins';

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 85),
          padding: const EdgeInsets.fromLTRB(16, 55, 16, 20),
          decoration: BoxDecoration(
            color: const Color(0xFFF1D8B4),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF8D4214), width: 7),
            boxShadow: const [
              BoxShadow(
                color: Color(0x88000000),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildResultPlayerRow(
                name: topName,
                avatarPath: topAvatar,
                isBoy: topIsBoy,
                coinText: topCoins,
              ),
              const SizedBox(height: 10),
              _buildResultPlayerRow(
                name: botName,
                avatarPath: botAvatar,
                isBoy: botIsBoy,
                coinText: botCoins,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE8455A),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        Navigator.pop(context);
                      },
                      child: Text(
                        'HOME',
                        style: GoogleFonts.lilitaOne(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: won
                            ? const Color(0xFF38B83A)
                            : const Color(0xFF3D7EFF),
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        setState(() {
                          if (won) round++;
                          startMatch();
                        });
                      },
                      child: Text(
                        won ? 'PLAY AGAIN' : 'TRY AGAIN',
                        style: GoogleFonts.lilitaOne(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          child: Image.asset(
            won
                ? 'assets/images/win_header_clean.png'
                : 'assets/images/lose_header_clean.png',
            width: 260,
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
  }

  Widget _buildResultPlayerRow({
    required String name,
    required String avatarPath,
    required bool isBoy,
    required String coinText,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE2CCA8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC7A97E), width: 1.5),
      ),
      child: Row(
        children: [
          // Avatar circle
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isBoy ? const Color(0xFF35A7FF) : const Color(0xFFFF5E99),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                avatarPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.person, color: Colors.white, size: 22),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Name capsule + 7 status dashes
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Name pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    name.toUpperCase(),
                    style: GoogleFonts.lilitaOne(
                      color: const Color(0xFF2C3242),
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                const SizedBox(height: 4),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    _ResultDash(color: Color(0xFF23BB58)),
                    _ResultDash(color: Color(0xFFBB2D35)),
                    _ResultDash(color: Color(0xFF23BB58)),
                    _ResultDash(color: Color(0xFFBB2D35)),
                    _ResultDash(color: Color(0xFF23BB58)),
                    _ResultDash(color: Color(0xFFBB2D35)),
                    _ResultDash(color: Color(0xFF23BB58)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFC9B08B),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/coin.png',
                  width: 18,
                  height: 18,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.monetization_on,
                    color: Color(0xFFFFD700),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  coinText,
                  style: GoogleFonts.lilitaOne(
                    color: Colors.white,
                    fontSize: 13,
                    shadows: const [
                      Shadow(
                        color: Colors.black45,
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1E36),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // background (create.png wooden arena backdrop)
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) =>
                Image.asset('assets/images/bgimage.png', fit: BoxFit.cover),
          ),

          SafeArea(
            child: Column(
              children: [
                topBar(),
                Expanded(child: buildBoard()),
                bottomBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget topBar() {
    final lowTime = secondsLeft <= 10;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              playerTag(
                widget.player1Name,
                const Color(0xFF2C86DE),
                image: widget.player1Image,
              ),
              Text(
                '${secondsLeft}s',
                style: GoogleFonts.lilitaOne(
                  fontSize: 26,
                  color: lowTime ? Colors.redAccent : const Color(0xFFFFD54F),
                ),
              ),
              playerTag(widget.player2Name, const Color(0xFFFF5E99)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'ROUND $round',
            style: GoogleFonts.lilitaOne(fontSize: 22, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget playerTag(String name, Color color, {Uint8List? image}) {
    return Column(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: color,
          backgroundImage: image != null ? MemoryImage(image) : null,
          child: image == null
              ? const Icon(Icons.person, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 3),
        Text(
          name,
          style: GoogleFonts.lilitaOne(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }

  Widget bottomBar() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'YOUR PUCKS: ${countMine()}',
            style: GoogleFonts.lilitaOne(color: Colors.white70),
          ),
          Text(
            'OPPONENT: ${countTheirs()}',
            style: GoogleFonts.lilitaOne(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget buildBoard() {
    return LayoutBuilder(
      builder: (context, box) {
        double w = box.maxWidth - 28;
        double h = w * 2;
        if (h > box.maxHeight) {
          h = box.maxHeight;
          w = h / 2;
        }

        if ((w - boardW).abs() > 1 || (h - boardH).abs() > 1) {
          for (final p in pucks) {
            p.pos = Offset(p.pos.dx * w / boardW, p.pos.dy * h / boardH);
          }
          boardW = w;
          boardH = h;
        }

        final puckW = w * 0.125;

        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/board_clean.png',
                    fit: BoxFit.fill,
                    errorBuilder: (c, e, s) =>
                        Container(color: const Color(0xFFD9A066)),
                  ),
                ),

                Positioned.fill(
                  child: CustomPaint(painter: BoardPainter(this)),
                ),

                for (final p in pucks)
                  Positioned(
                    left: p.pos.dx - puckW / 2,
                    top: p.pos.dy - puckW / 2,
                    child: SizedBox(
                      width: puckW,
                      height: puckW,
                      child: Image.asset(
                        p.isPlayer
                            ? 'assets/images/puck_black.png'
                            : 'assets/images/puck_white.png',
                        errorBuilder: (c, e, s) => Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.isPlayer
                                ? const Color(0xFF222226)
                                : const Color(0xFFF0EFEB),
                          ),
                        ),
                      ),
                    ),
                  ),

                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanDown: onPanDown,
                    onPanUpdate: onPanUpdate,
                    onPanEnd: onPanEnd,
                    onPanCancel: onPanCancel,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
class BoardPainter extends CustomPainter {
  final _OneVsOneGameScreenState game;
  BoardPainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    for (final bar in game.getBars()) {
      final topH = bar.height * 0.60;
      final bottomRect = Rect.fromLTRB(
        bar.left,
        bar.top + topH,
        bar.right,
        bar.bottom,
      );
      final topRect = Rect.fromLTRB(
        bar.left,
        bar.top,
        bar.right,
        bar.top + topH,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          bar.shift(const Offset(0, 3.5)),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bottomRect, const Radius.circular(3)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFA14918), Color(0xFF702F0B)],
          ).createShader(bottomRect),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(topRect, const Radius.circular(3)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFA24A), Color(0xFFF38B28)],
          ).createShader(topRect),
      );
      canvas.drawLine(
        Offset(bar.left, bar.top + 1.2),
        Offset(bar.right, bar.top + 1.2),
        Paint()
          ..color = const Color(0xFFFFD49E)
          ..strokeWidth = 1.6,
      );
    }

    final topY = game.boardH * 0.14;
    final bottomY = game.boardH * 0.86;

    final anchorL = Offset(game.left, bottomY);
    final anchorR = Offset(game.right, bottomY);
    final topAnchorL = Offset(game.left, topY);
    final topAnchorR = Offset(game.right, topY);

    void drawPeg(Offset pos) {
      canvas.drawCircle(
        pos + const Offset(0, 1.8),
        4.2,
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawCircle(pos, 4.0, Paint()..color = const Color(0xFF6D3E10));
      canvas.drawCircle(pos, 3.0, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawCircle(
        pos - const Offset(0.9, 0.9),
        1.0,
        Paint()..color = Colors.white,
      );
    }

    drawPeg(topAnchorL);
    drawPeg(topAnchorR);
    drawPeg(anchorL);
    drawPeg(anchorR);

    canvas.drawLine(
      topAnchorL,
      topAnchorR,
      Paint()
        ..color = const Color(0xFF16161A)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      topAnchorL,
      topAnchorR,
      Paint()
        ..color = const Color(0xFF4C4C54)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    final dragged = game.selectedPuck;
    final bool isDraggingPlayerPuck = dragged != null && dragged.isPlayer;

    if (isDraggingPlayerPuck) {
      final puckPos = dragged.pos;
      final r = game.puckRadius;

      final stretchDist =
          (puckPos.dy - bottomY).abs() +
              (puckPos.dx - game.boardW / 2).abs() * 0.35;
      final strokeW = (4.8 - (stretchDist / 120.0).clamp(0.0, 1.8)).clamp(
        3.0,
        5.0,
      );

      final vL = puckPos - anchorL;
      final vR = puckPos - anchorR;
      final dirL = vL.direction;
      final dirR = vR.direction;

      final contactL = puckPos + Offset(-sin(dirL), cos(dirL)) * (r * 0.75);
      final contactR = puckPos + Offset(sin(dirR), -cos(dirR)) * (r * 0.75);

      final shadowPath = Path()
        ..moveTo(anchorL.dx, anchorL.dy + 3.0)
        ..lineTo(contactL.dx, contactL.dy + 3.0)
        ..quadraticBezierTo(
          puckPos.dx,
          puckPos.dy + r * 0.8 + 3.0,
          contactR.dx,
          contactR.dy + 3.0,
        )
        ..lineTo(anchorR.dx, anchorR.dy + 3.0);

      canvas.drawPath(
        shadowPath,
        Paint()
          ..color = const Color(0x44000000)
          ..strokeWidth = strokeW
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      final bandPath = Path()
        ..moveTo(anchorL.dx, anchorL.dy)
        ..lineTo(contactL.dx, contactL.dy)
        ..quadraticBezierTo(
          puckPos.dx,
          puckPos.dy + r * 0.8,
          contactR.dx,
          contactR.dy,
        )
        ..lineTo(anchorR.dx, anchorR.dy);

      canvas.drawPath(
        bandPath,
        Paint()
          ..color = const Color(0xFF16161A)
          ..strokeWidth = strokeW
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.drawPath(
        bandPath,
        Paint()
          ..color = const Color(0xFF4C4C54)
          ..strokeWidth = strokeW * 0.35
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      final wobble = game.rubberBandWobble;
      if (wobble > 0.01) {
        final wobbleY = sin(game.ticks * 0.9) * (wobble * 7.0);
        final mid = Offset(game.boardW / 2, bottomY + wobbleY);

        final wobblePath = Path()
          ..moveTo(anchorL.dx, anchorL.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, anchorR.dx, anchorR.dy);

        canvas.drawPath(
          wobblePath,
          Paint()
            ..color = const Color(0xFF16161A)
            ..strokeWidth = 4.2
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawPath(
          wobblePath,
          Paint()
            ..color = const Color(0xFF4C4C54)
            ..strokeWidth = 1.4
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawLine(
          anchorL,
          anchorR,
          Paint()
            ..color = const Color(0xFF16161A)
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          anchorL,
          anchorR,
          Paint()
            ..color = const Color(0xFF4C4C54)
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final start = game.dragStart;
    final curr = game.dragCurrent;
    if (dragged != null && start != null && curr != null) {
      final pull = start - curr;
      if (pull.distance > 8) {
        double dir = pull.direction;
        if (sin(dir) < -0.2) {
          final targetGapX = game.gapX();
          final angleToGap =
              (Offset(targetGapX, game.midY) - dragged.pos).direction;
          final angleDiff = (dir - angleToGap).abs();
          if (angleDiff < 0.28) {
            dir = angleToGap * 0.75 + dir * 0.25;
          }
        }
        final aimDist = (pull.distance * 2.8).clamp(40.0, 220.0);
        const int dotCount = 10;

        for (int i = 1; i <= dotCount; i++) {
          final t = i / dotCount;
          final dotPos = dragged.pos + Offset.fromDirection(dir, aimDist * t);
          final dotPaint = Paint()
            ..color = Color.fromRGBO(0, 229, 255, (t * 0.85).clamp(0.2, 0.95));
          canvas.drawCircle(dotPos, 1.8 + t * 2.2, dotPaint);
        }

        final tip = dragged.pos + Offset.fromDirection(dir, aimDist);
        final leftWing = tip + Offset.fromDirection(dir + 2.5, 10);
        final rightWing = tip + Offset.fromDirection(dir - 2.5, 10);
        final arrowPath = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(leftWing.dx, leftWing.dy)
          ..lineTo(rightWing.dx, rightWing.dy)
          ..close();
        canvas.drawPath(arrowPath, Paint()..color = const Color(0xFF00E5FF));
      }
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}

class _ResultDash extends StatelessWidget {
  final Color color;
  const _ResultDash({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 2.0),
      width: 7,
      height: 3,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
}