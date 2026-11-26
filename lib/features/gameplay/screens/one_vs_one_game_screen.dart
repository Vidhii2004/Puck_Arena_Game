import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/gameplay/screens/win_loss_screen.dart';
import 'package:puckarena/features/gameplay/screens/pause_screen.dart';
import 'package:puckarena/features/home/screens/home_screen.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/services/sound_service.dart';
import 'package:puckarena/core/services/lan_multiplayer_service.dart';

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
  final int totalRounds;
  final bool showTutorialHint;

  final bool vsBot;

  final bool? isHost;
  final String? player1DeviceName;
  final String? player2DeviceName;
  final String? title;

  const OneVsOneGameScreen({
    super.key,
    this.roomCode,
    this.entryFee = 100,
    this.player1Name = 'JOHN_SNOW',
    this.player2Name = 'OPPONENT',
    this.player1Image,
    this.roundNumber = 1,
    this.totalRounds = 1,
    this.showTutorialHint = false,
    this.vsBot = false,
    this.isHost,
    this.player1DeviceName,
    this.player2DeviceName,
    this.title,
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
  int? _activePointerId;

  double boardW = 310;
  double boardH = 620;

  int round = 1;
  int secondsLeft = 90;
  int ticks = 0;
  double rubberBandWobble = 0.0;
  bool gameOver = false;
  bool isPaused = false;

  late AnimationController loop;
  Timer? clockTimer;
  Timer? aiTimer;

  StreamSubscription<DatabaseEvent>? _shotsSubscription;
  StreamSubscription<DatabaseEvent>? _syncSubscription;
  StreamSubscription<DatabaseEvent>? _gameOverSubscription;
  Timer? _hostSyncTimer;
  Timer? _botBackfillTimer;

  StreamSubscription<Map<String, dynamic>>? _lanShotSub;
  StreamSubscription<Map<String, dynamic>>? _lanDragSub;
  StreamSubscription<List<dynamic>>? _lanSyncSub;
  StreamSubscription<String>? _lanGameOverSub;
  Timer? _lanHostSyncTimer;

  late final String _myUid;
  bool _isOnlineMatch = false;

  int _lastNetShotMs = 0;
  static const int _botBackfillAfterMs = 8000;
  final Map<Puck, int> _localShotGraceUntilMs = {};
  Puck? _remoteDraggedPuck;
  int _remoteDragUntilMs = 0;
  int _lastPhysicsMs = 0;
  int _lastDragSentMs = 0;
  int _lastLanIdleSyncMs = 0;

  String get _matchPath => 'matches/${widget.roomCode}/round_$round';

  static const int _minTicksBeforeResult = 120;

  double get left => boardW * 0.10;
  double get right => boardW * 0.90;
  double get top => boardH * 0.05;
  double get bottom => boardH * 0.95;
  double get midY => boardH / 2;
  double get puckRadius => boardW * 0.0625;
  double get barThickness => boardW * 0.082;

  @override
  void initState() {
    super.initState();
    round = widget.roundNumber < 1 ? 1 : widget.roundNumber;
    _myUid = UserManager.uid.isNotEmpty
        ? UserManager.uid
        : 'player_${DateTime.now().millisecondsSinceEpoch}';

    _isOnlineMatch =
        !widget.vsBot &&
        !LanMultiplayerService.instance.isLanConnected &&
        widget.roomCode != null &&
        widget.roomCode!.isNotEmpty &&
        !widget.roomCode!.startsWith('bot_') &&
        !widget.roomCode!.startsWith('LOCAL_');

    debugPrint(
      'OneVsOne: roomCode=${widget.roomCode} vsBot=${widget.vsBot} '
      'online=$_isOnlineMatch lan=${LanMultiplayerService.instance.isLanConnected}',
    );

    _lastNetShotMs = DateTime.now().millisecondsSinceEpoch;

    startMatch();
    if (!widget.vsBot) {
      _initLanMultiplayer();
    }
    if (_isOnlineMatch) {
      _initNetworkMultiplayer();
    }

    loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(updatePhysics);
    loop.repeat();
  }

  void _handleRemoteShot(Map<dynamic, dynamic> val) {
    if (!mounted || gameOver) return;
    final senderUid = val['senderUid']?.toString();
    if (senderUid != null && senderUid == _myUid) return;

    _lastNetShotMs = DateTime.now().millisecondsSinceEpoch;

    final double nx = (val['nx'] as num?)?.toDouble() ?? 0.5;
    final double ny = (val['ny'] as num?)?.toDouble() ?? 0.2;
    final double nvx = (val['nvx'] as num?)?.toDouble() ?? 0.0;
    final double nvy = (val['nvy'] as num?)?.toDouble() ?? 0.0;
    final int idx = (val['idx'] as num?)?.toInt() ?? -1;

    // Both X and Y are inverted for 180-degree board orientation between the two devices
    final targetX = (1.0 - nx) * boardW;
    final targetY = (1.0 - ny) * boardH;
    final targetVx = -nvx * boardW;
    final targetVy = -nvy * boardH;
    final targetPos = Offset(targetX, targetY);
    final targetVel = Offset(targetVx, targetVy);

    Puck? bestPuck;
    // 1. Try exact mirrored index (9 - idx)
    final mirroredIndex = (pucks.length - 1) - idx;
    if (idx >= 0 && mirroredIndex >= 0 && mirroredIndex < pucks.length) {
      final candidate = pucks[mirroredIndex];
      if (candidate != selectedPuck) {
        bestPuck = candidate;
      }
    }

    // 2. Fallback to closest candidate if index was invalid
    if (bestPuck == null) {
      double minDist = double.infinity;
      for (final p in pucks) {
        if (p == selectedPuck) continue;
        final d = (p.pos - targetPos).distance;
        if (d < minDist) {
          minDist = d;
          bestPuck = p;
        }
      }
    }

    if (bestPuck != null) {
      if (_remoteDraggedPuck == bestPuck) {
        _remoteDraggedPuck = null;
      }
      bestPuck.pos = targetPos;
      bestPuck.vel = targetVel;
      rubberBandWobble = 0.9;
      HapticFeedback.lightImpact();
      try {
        SoundService.instance.playPuckHit();
      } catch (_) {}
      final bool hostFlag = LanMultiplayerService.instance.isLanConnected
          ? LanMultiplayerService.instance.isHost
          : (widget.isHost ?? LanMultiplayerService.instance.isHost);
      if (hostFlag && LanMultiplayerService.instance.isLanConnected) {
        _sendLanSyncSnapshot();
      }
      setState(() {});
    }
  }

  void _handleRemoteSync(List<dynamic> rawList) {
    if (!mounted || gameOver) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    bool changed = false;

    for (int i = 0; i < rawList.length && i < pucks.length; i++) {
      final pMap = rawList[i];
      if (pMap is Map) {
        final double rx = (pMap['x'] as num?)?.toDouble() ?? 0.5;
        final double ry = (pMap['y'] as num?)?.toDouble() ?? 0.5;
        final double rvx = (pMap['vx'] as num?)?.toDouble() ?? 0.0;
        final double rvy = (pMap['vy'] as num?)?.toDouble() ?? 0.0;

        final targetPos = Offset((1.0 - rx) * boardW, (1.0 - ry) * boardH);
        final targetVel = Offset(-rvx * boardW, -rvy * boardH);

        final mirroredIndex = (pucks.length - 1) - i;
        if (mirroredIndex >= 0 && mirroredIndex < pucks.length) {
          final p = pucks[mirroredIndex];
          final graceUntil = _localShotGraceUntilMs[p] ?? 0;
          if (p == selectedPuck || nowMs < graceUntil) continue;

          final dist = (p.pos - targetPos).distance;
          final bothStopped =
              p.vel.distance < 0.25 && targetVel.distance < 0.25;
          if (dist > 20 || (bothStopped && dist > 0.2)) {
            p.pos = targetPos;
            p.vel = targetVel;
            changed = true;
          } else if (dist > 0.2) {
            p.pos = Offset.lerp(p.pos, targetPos, 0.75)!;
            p.vel = targetVel;
            changed = true;
          }
        }
      }
    }

    final syncedSec = LanMultiplayerService.instance.syncedSecondsNotifier.value;
    if (syncedSec != null && syncedSec != secondsLeft) {
      secondsLeft = syncedSec;
      changed = true;
    }

    if (changed) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _shotsSubscription?.cancel();
    _syncSubscription?.cancel();
    _gameOverSubscription?.cancel();
    _hostSyncTimer?.cancel();
    _botBackfillTimer?.cancel();

    _lanShotSub?.cancel();
    _lanDragSub?.cancel();
    _lanSyncSub?.cancel();
    _lanGameOverSub?.cancel();
    _lanHostSyncTimer?.cancel();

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
      _handleRemoteShot(val);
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
      _hostSyncTimer = Timer.periodic(const Duration(milliseconds: 600), (_) {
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
        _handleRemoteSync(rawList);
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

  void _sendLanSyncSnapshot() {
    if (!mounted || gameOver || !LanMultiplayerService.instance.isLanConnected) {
      return;
    }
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
    LanMultiplayerService.instance.sendPuckSync(list, secondsLeft: secondsLeft);
  }

  void _handleRemoteDrag(Map<String, dynamic> val) {
    if (!mounted || gameOver) return;
    final int idx = (val['idx'] as num?)?.toInt() ?? -1;
    final double nx = (val['nx'] as num?)?.toDouble() ?? 0.5;
    final double ny = (val['ny'] as num?)?.toDouble() ?? 0.2;
    final mirroredIndex = (pucks.length - 1) - idx;
    if (idx >= 0 && mirroredIndex >= 0 && mirroredIndex < pucks.length) {
      final p = pucks[mirroredIndex];
      if (p == selectedPuck) return;
      _remoteDraggedPuck = p;
      _remoteDragUntilMs = DateTime.now().millisecondsSinceEpoch + 180;
      p.pos = Offset((1.0 - nx) * boardW, (1.0 - ny) * boardH);
      p.vel = Offset.zero;
      setState(() {});
    }
  }

  void _initLanMultiplayer() {
    debugPrint('OneVsOne: Initializing LAN Hotspot/Wi-Fi Multiplayer sync...');

    _lanShotSub = LanMultiplayerService.instance.shotStream.listen((val) {
      if (!mounted || gameOver) return;
      _handleRemoteShot(val);
    });

    _lanDragSub = LanMultiplayerService.instance.dragStream.listen((val) {
      if (!mounted || gameOver) return;
      _handleRemoteDrag(val);
    });

    _lanSyncSub = LanMultiplayerService.instance.syncStream.listen((rawList) {
      if (!mounted || gameOver) return;
      _handleRemoteSync(rawList);
    });

    final bool hostFlag = LanMultiplayerService.instance.isLanConnected
        ? LanMultiplayerService.instance.isHost
        : (widget.isHost ?? LanMultiplayerService.instance.isHost);
    if (hostFlag) {
      _sendLanSyncSnapshot();
      _lanHostSyncTimer?.cancel();
      _lanHostSyncTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
        if (!mounted || gameOver) return;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final anyMoving = pucks.any((p) => p.vel.distance > 0.05) || selectedPuck != null;
        if (anyMoving || nowMs - _lastLanIdleSyncMs >= 250) {
          _lastLanIdleSyncMs = nowMs;
          _sendLanSyncSnapshot();
        }
      });
    }

    _lanGameOverSub = LanMultiplayerService.instance.gameOverStream.listen((
      winnerRole,
    ) {
      if (!mounted || gameOver) return;
      if (ticks < _minTicksBeforeResult) return;
      final bool amHost =
          widget.isHost ?? LanMultiplayerService.instance.isHost;
      final String myResult;
      if (winnerRole == 'host_won') {
        myResult = amHost ? 'win' : 'lose';
      } else if (winnerRole == 'guest_won') {
        myResult = amHost ? 'lose' : 'win';
      } else if (winnerRole == 'win') {
        myResult = 'lose';
      } else if (winnerRole == 'lose') {
        myResult = 'win';
      } else {
        myResult = 'draw';
      }
      endGame(myResult, fromNetwork: true);
    });
  }

  void _sendShotEvent(Puck p) {
    _localShotGraceUntilMs[p] = DateTime.now().millisecondsSinceEpoch + 250;
    if (LanMultiplayerService.instance.isLanConnected) {
      LanMultiplayerService.instance.sendShot(
        idx: pucks.indexOf(p),
        nx: p.pos.dx / boardW,
        ny: p.pos.dy / boardH,
        nvx: p.vel.dx / boardW,
        nvy: p.vel.dy / boardH,
      );
      final bool hostFlag = LanMultiplayerService.instance.isHost;
      if (hostFlag) {
        _sendLanSyncSnapshot();
      }
    }
    if (_isOnlineMatch) {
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
  }

  void startMatch() {
    gameOver = false;
    isPaused = false;
    secondsLeft = 90;
    ticks = 0;
    _resetPointerState();
    _localShotGraceUntilMs.clear();
    _remoteDraggedPuck = null;
    placePucks();

    clockTimer?.cancel();
    clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (gameOver || isPaused) return;
      setState(() => secondsLeft--);
      if (secondsLeft <= 0) {
        final bool isLanClient = LanMultiplayerService.instance.isLanConnected &&
            !LanMultiplayerService.instance.isHost;
        if (!isLanClient) {
          final mine = countMine();
          final theirs = countTheirs();
          endGame(mine < theirs ? 'win' : (mine > theirs ? 'lose' : 'draw'));
        }
      }
    });

    if (!_isOnlineMatch && !LanMultiplayerService.instance.isLanConnected) {
      aiTimer?.cancel();
      _scheduleOpponentShoot();
    }
  }

  void placePucks() {
    pucks.clear();
    final xs = [0.18, 0.34, 0.50, 0.66, 0.82];
    final playerYs = [0.84, 0.81, 0.77, 0.81, 0.84];
    final oppYs = [0.16, 0.19, 0.23, 0.19, 0.16];
    for (int i = 0; i < xs.length; i++) {
      pucks.add(Puck(Offset(boardW * xs[i], boardH * playerYs[i]), true));
      pucks.add(Puck(Offset(boardW * xs[i], boardH * oppYs[i]), false));
    }
  }

  int countMine() => pucks.where((p) => p.pos.dy > midY).length;
  int countTheirs() => pucks.where((p) => p.pos.dy <= midY).length;

  bool get _isMirroredClient {
    if (LanMultiplayerService.instance.isLanConnected) {
      return !LanMultiplayerService.instance.isHost;
    }
    return widget.isHost == false;
  }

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
        return [
          _isMirroredClient
              ? Rect.fromLTRB(right - playW * 0.65, y1, right, y2)
              : Rect.fromLTRB(left, y1, left + playW * 0.65, y2),
        ];
      case 2:
        final sign = _isMirroredClient ? -1.0 : 1.0;
        final centerX = left + playW * (0.5 + sign * 0.20 * sin(ticks * 0.03));
        final halfW = playW * 0.18;
        return [Rect.fromLTRB(centerX - halfW, y1, centerX + halfW, y2)];
      default:
        // Round 4 uses angled chevron funnel obstacles, returned by getAngledBars()
        return const [];
    }
  }

  List<({Offset a, Offset b, double thickness})> getAngledBars() {
    if ((round - 1) % 4 != 3) return const [];
    final playW = right - left;
    final armH = boardH * 0.085;
    final t = barThickness * 0.88;
    return [
      // Left chevron `<` (apex on left wall, arms extend down-right and up-right)
      (
        a: Offset(left, midY),
        b: Offset(left + playW * 0.32, midY - armH),
        thickness: t,
      ),
      (
        a: Offset(left, midY),
        b: Offset(left + playW * 0.32, midY + armH),
        thickness: t,
      ),
      // Right chevron `>` (apex on right wall, arms extend down-left and up-left)
      (
        a: Offset(right, midY),
        b: Offset(right - playW * 0.32, midY - armH),
        thickness: t,
      ),
      (
        a: Offset(right, midY),
        b: Offset(right - playW * 0.32, midY + armH),
        thickness: t,
      ),
    ];
  }

  double gapX() {
    final playW = right - left;
    switch ((round - 1) % 4) {
      case 0:
      case 3:
        return boardW / 2;
      case 1:
        return _isMirroredClient ? (left + playW * 0.15) : (left + playW * 0.85);
      default:
        final bars = getBars();
        if (bars.isEmpty) return boardW / 2;
        final block = bars.first;
        return block.center.dx > boardW / 2
            ? left + playW * 0.15
            : right - playW * 0.15;
    }
  }

  void updatePhysics() {
    if (gameOver || isPaused) {
      _lastPhysicsMs = DateTime.now().millisecondsSinceEpoch;
      return;
    }
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final double dt = _lastPhysicsMs == 0
          ? 1.0
          : ((nowMs - _lastPhysicsMs) / 16.6667).clamp(0.25, 2.0);
      _lastPhysicsMs = nowMs;

      ticks++;

      if (rubberBandWobble > 0.001) {
        rubberBandWobble *= pow(0.88, dt).toDouble();
        if (rubberBandWobble < 0.01) rubberBandWobble = 0.0;
      }

      final bool isLanClient = LanMultiplayerService.instance.isLanConnected &&
          !LanMultiplayerService.instance.isHost;
      final r = puckRadius;
      final bars = getBars();

      for (final p in pucks) {
        if (p == selectedPuck) continue;
        if (p == _remoteDraggedPuck && nowMs < _remoteDragUntilMs) continue;

        // Finite validation to prevent NaN/Infinity poisoning
        if (!p.pos.dx.isFinite ||
            !p.pos.dy.isFinite ||
            !p.vel.dx.isFinite ||
            !p.vel.dy.isFinite) {
          p.pos = Offset(
            boardW * 0.5,
            p.isPlayer ? boardH * 0.8 : boardH * 0.2,
          );
          p.vel = Offset.zero;
        }

        p.vel = p.vel * pow(0.982, dt).toDouble();
        if (p.vel.distance < 0.2) p.vel = Offset.zero;

        // Cap maximum speed to prevent tunneling and physics explosions
        const double maxSpeed = 38.0;
        if (p.vel.distance > maxSpeed) {
          p.vel = Offset.fromDirection(p.vel.direction, maxSpeed);
        }

        p.pos += p.vel * dt;

        // On LAN client, let Host's 33ms stream be authoritative for collisions
        // (except during the 250ms grace window right after Client shoots a puck)
        final graceUntil = _localShotGraceUntilMs[p] ?? 0;
        if (isLanClient && nowMs >= graceUntil) {
          continue;
        }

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

        final angledBars = getAngledBars();
        for (final bar in angledBars) {
          final a = bar.a;
          final b = bar.b;
          final ab = b - a;
          final ap = p.pos - a;
          final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
          final t = lenSq > 0 ? (ap.dx * ab.dx + ap.dy * ab.dy) / lenSq : 0.0;
          final clampedT = t.clamp(0.0, 1.0);
          final closest = a + ab * clampedT;
          final diff = p.pos - closest;
          final dist = diff.distance;
          final minDist = r + bar.thickness / 2;

          if (dist < minDist) {
            final normal = dist > 0.001 ? diff / dist : const Offset(0, 1);
            p.pos = closest + normal * minDist;
            final speedIntoBar = p.vel.dx * normal.dx + p.vel.dy * normal.dy;
            if (speedIntoBar < 0) {
              p.vel -= normal * (1.3 * speedIntoBar);
            }
          }
        }
      }

      if (!isLanClient) {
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
      }

      setState(() {});

      if (!isLanClient &&
          ticks > _minTicksBeforeResult &&
          !gameOver &&
          pucks.length >= 10) {
        final mine = countMine();
        final theirs = countTheirs();
        if (mine == 0 && theirs > 0) {
          endGame('win');
        } else if (theirs == 0 && mine > 0) {
          endGame('lose');
        }
      }
    } catch (e, st) {
      debugPrint('updatePhysics error caught safely: $e\n$st');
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
    if (gameOver ||
        _isOnlineMatch ||
        LanMultiplayerService.instance.isLanConnected)
      return;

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
      if (!gameOver && !isPaused && mounted) {
        opponentShoot();
        _scheduleOpponentShoot();
      } else if (isPaused && mounted && !gameOver) {
        _scheduleOpponentShoot();
      }
    });
  }

  void _resetPointerState() {
    _activePointerId = null;
    selectedPuck = null;
    dragStart = null;
    dragCurrent = null;
    puckBasePos = null;
  }

  void _handlePointerDown(PointerDownEvent e) {
    if (gameOver || isPaused) return;

    // Multi-touch isolation: If already dragging a puck with one finger,
    // ignore additional finger touches so touching everywhere never freezes/cancels the drag.
    if (_activePointerId != null) return;

    final touchPos = e.localPosition;
    Puck? closestPuck;
    double closestDist = double.infinity;

    for (final p in pucks) {
      if (p.pos.dy > midY) {
        final dist = (p.pos - touchPos).distance;
        if (dist < puckRadius * 4.5 && dist < closestDist) {
          closestDist = dist;
          closestPuck = p;
        }
      }
    }

    if (closestPuck != null) {
      _activePointerId = e.pointer;
      selectedPuck = closestPuck;
      dragStart = touchPos;
      dragCurrent = touchPos;
      puckBasePos = closestPuck.pos;
      HapticFeedback.selectionClick();
      setState(() {});
    }
  }

  void _handlePointerMove(PointerMoveEvent e) {
    if (gameOver || isPaused) return;
    if (_activePointerId == null || e.pointer != _activePointerId) return;

    final p = selectedPuck;
    final base = puckBasePos;
    if (p == null || dragStart == null || base == null) return;

    dragCurrent = e.localPosition;
    final pull = dragCurrent! - dragStart!;

    final double maxStretch = boardH * 0.22;
    final pullDist = pull.distance;
    final pullDir = pull.direction;
    final effectiveDist = (pullDist * 0.90).clamp(0.0, maxStretch);

    final targetX = base.dx + cos(pullDir) * effectiveDist;
    final targetY = base.dy + sin(pullDir) * effectiveDist;

    final minX = left + puckRadius;
    final maxX = right - puckRadius;
    final clampedX = minX <= maxX ? targetX.clamp(minX, maxX) : targetX;

    final minY = midY + barThickness / 2 + puckRadius + 6;
    final maxY = bottom - puckRadius;
    final clampedY = minY <= maxY ? targetY.clamp(minY, maxY) : targetY;

    p.pos = Offset(clampedX, clampedY);
    if (LanMultiplayerService.instance.isLanConnected) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - _lastDragSentMs >= 33) {
        _lastDragSentMs = nowMs;
        LanMultiplayerService.instance.sendDrag(
          idx: pucks.indexOf(p),
          nx: p.pos.dx / boardW,
          ny: p.pos.dy / boardH,
        );
      }
    }
    setState(() {});
  }

  void _handlePointerUp(PointerUpEvent e) {
    if (gameOver || isPaused) {
      _resetPointerState();
      return;
    }
    if (_activePointerId == null || e.pointer != _activePointerId) return;

    final p = selectedPuck;
    final start = dragStart;
    final curr = dragCurrent ?? e.localPosition;
    final base = puckBasePos;

    if (p != null && start != null && base != null) {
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

        if (_isOnlineMatch || LanMultiplayerService.instance.isLanConnected) {
          _sendShotEvent(p);
        }
      } else {
        p.pos = base;
        p.vel = Offset.zero;
      }
    }

    _resetPointerState();
    setState(() {});
  }

  void _handlePointerCancel(PointerCancelEvent e) {
    if (_activePointerId != null && e.pointer == _activePointerId) {
      if (selectedPuck != null && puckBasePos != null) {
        selectedPuck!.pos = puckBasePos!;
        selectedPuck!.vel = Offset.zero;
      }
      _resetPointerState();
      setState(() {});
    }
  }



  bool _resolving = false;

  String? _resultFromRecord(dynamic val) {
    if (val is! Map) return null;
    final bool amHost = widget.isHost ?? LanMultiplayerService.instance.isHost;
    if (val['winnerRole'] != null) {
      final role = val['winnerRole'].toString();
      if (role == 'draw') return 'draw';
      return role == (amHost ? 'host' : 'guest') ? 'win' : 'lose';
    }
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
    gameOver = true;
    _resetPointerState();
    clockTimer?.cancel();
    aiTimer?.cancel();
    _hostSyncTimer?.cancel();
    _lanHostSyncTimer?.cancel();
    _botBackfillTimer?.cancel();
    loop.stop();

    if (LanMultiplayerService.instance.isLanConnected && !fromNetwork) {
      final bool amHost =
          widget.isHost ?? LanMultiplayerService.instance.isHost;
      final String winnerRole = result == 'win'
          ? (amHost ? 'host_won' : 'guest_won')
          : (result == 'lose' ? (amHost ? 'guest_won' : 'host_won') : 'draw');
      LanMultiplayerService.instance.sendGameOver(winnerRole);
    }
    if (_isOnlineMatch && !fromNetwork) {
      _resolveOnlineResult(result);
      return;
    }
    _finishGame(result);
  }

  Future<void> _resolveOnlineResult(String result) async {
    if (_resolving) return;
    _resolving = true;
    String finalResult = result;
    try {
      final bool amHost =
          widget.isHost ?? LanMultiplayerService.instance.isHost;
      final ref = FirebaseDatabase.instance.ref('$_matchPath/game_over');
      final tx = await ref.runTransaction((current) {
        if (current is Map &&
            (current['winnerRole'] != null ||
                current['winnerId'] != null ||
                current['loserId'] != null ||
                current['draw'] == true)) {
          return Transaction.abort(); // someone already decided this round
        }
        final data = <String, dynamic>{
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'winnerRole': result == 'win'
              ? (amHost ? 'host' : 'guest')
              : (result == 'lose' ? (amHost ? 'guest' : 'host') : 'draw'),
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
    gameOver = true;
    clockTimer?.cancel();
    aiTimer?.cancel();
    _hostSyncTimer?.cancel();
    _lanHostSyncTimer?.cancel();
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
          totalRounds: widget.totalRounds,
          player1Name: _p1DisplayName,
          player2Name: _p2DisplayName,
          player1Image: widget.player1Image,
          roomCode: widget.roomCode,
          vsBot: widget.vsBot,
          isHost: widget.isHost,
          player1DeviceName: widget.player1DeviceName,
          player2DeviceName: widget.player2DeviceName,
        ),
      ),
    );
  }

  void _handleBackPress() {
    HapticFeedback.lightImpact();
    if (gameOver) {
      Navigator.of(context).maybePop();
      return;
    }
    if (isPaused) {
      Navigator.of(context, rootNavigator: true).maybePop();
      return;
    }
    _showPauseDialog();
  }

  void _showPauseDialog() {
    if (gameOver || isPaused) return;
    _resetPointerState();
    setState(() {
      isPaused = true;
    });
    loop.stop();

    PauseScreen.show(
      context,
      onResume: () {
        if (mounted) {
          setState(() {
            isPaused = false;
          });
          loop.repeat();
          if (!_isOnlineMatch &&
              !LanMultiplayerService.instance.isLanConnected) {
            _scheduleOpponentShoot();
          }
        }
      },
      onRestart: () {
        if (mounted) {
          setState(() {
            isPaused = false;
            startMatch();
          });
          loop.repeat();
        }
      },
      onExit: () {
        LanMultiplayerService.instance.stopAll();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
      },
    );
  }

  String get _p1DisplayName {
    if (widget.player1Name.trim().isNotEmpty &&
        widget.player1Name.trim() != 'JOHN_SNOW') {
      return widget.player1Name.trim();
    }
    if (UserManager.username.isNotEmpty &&
        UserManager.username != 'JOHN_SNOW') {
      return UserManager.username;
    }
    if (widget.player1DeviceName != null &&
        widget.player1DeviceName!.isNotEmpty &&
        widget.player1DeviceName != 'My Device' &&
        widget.player1DeviceName != 'Mobile Device') {
      return widget.player1DeviceName!;
    }
    return widget.player1Name.trim().isNotEmpty
        ? widget.player1Name.trim()
        : 'PLAYER 1';
  }

  String get _p2DisplayName {
    if (widget.player2Name.trim().isNotEmpty &&
        widget.player2Name.trim() != 'Opponent' &&
        widget.player2Name.trim() != 'OPPONENT' &&
        widget.player2Name.trim() != 'REAL_PLAYER') {
      return widget.player2Name.trim();
    }
    if (widget.player2DeviceName != null &&
        widget.player2DeviceName!.isNotEmpty &&
        widget.player2DeviceName != 'Nearby Device' &&
        widget.player2DeviceName != 'Connected Device' &&
        widget.player2DeviceName != 'Real Mobile Device') {
      return widget.player2DeviceName!;
    }
    return widget.player2Name.trim().isNotEmpty
        ? widget.player2Name.trim()
        : 'PLAYER 2';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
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
      ),
    );
  }

  Widget topBar() {
    final lowTime = secondsLeft <= 10;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        children: [
          if (LanMultiplayerService.instance.isLanConnected)
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0x3300E676),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF00E676),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_tethering,
                    color: Color(0xFF00E676),
                    size: 10,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'HOTSPOT / WI-FI REAL DEVICE',
                    style: GoogleFonts.lilitaOne(
                      color: const Color(0xFF00E676),
                      fontSize: 9,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _handleBackPress,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5A2B).withValues(alpha: 0.70),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFFD54F),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: playerTag(
                    _p1DisplayName,
                    const Color(0xFF00C3FF),
                    image: widget.player1Image,
                    deviceName: widget.player1DeviceName,
                    isReal: false,
                    isPlayer1: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${secondsLeft}s',
                          style: GoogleFonts.lilitaOne(
                            fontSize: 20,
                            color: lowTime
                                ? Colors.redAccent
                                : const Color(0xFFFFD54F),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: _showPauseDialog,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5A2B)
                                  .withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFFD54F),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.pause_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.totalRounds > 1
                          ? 'ROUND $round / ${widget.totalRounds}'
                          : 'ROUND $round',
                      style: GoogleFonts.lilitaOne(
                        fontSize: 16,
                        color: Colors.white,
                        letterSpacing: 0.8,
                        shadows: const [
                          Shadow(
                            color: Colors.black87,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: playerTag(
                    _p2DisplayName,
                    const Color(0xFFFF2E93),
                    deviceName: widget.player2DeviceName,
                    isReal: LanMultiplayerService.instance.isLanConnected,
                    isPlayer1: false,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget playerTag(
    String name,
    Color color, {
    Uint8List? image,
    String? deviceName,
    bool isReal = false,
    bool isPlayer1 = true,
  }) {
    final avatarWidget = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipOval(
        child: image != null
            ? Image.memory(image, fit: BoxFit.cover)
            : Image.asset(
                isPlayer1
                    ? 'assets/images/person.png'
                    : 'assets/images/player2_avatar.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.person, color: Colors.white, size: 20),
              ),
      ),
    );

    final infoWidget = Column(
      crossAxisAlignment: isPlayer1
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: isPlayer1 ? Alignment.centerLeft : Alignment.centerRight,
            child: Text(
              name.toUpperCase(),
              style: GoogleFonts.lilitaOne(
                color: const Color(0xFF2C241E),
                fontSize: 10.5,
                letterSpacing: 0.3,
              ),
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(height: 3),
        _buildMiniDashes(isPlayer1: isPlayer1),
        if (deviceName != null && deviceName.isNotEmpty) ...[
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: isReal ? const Color(0x3300E676) : const Color(0x4D000000),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: isReal ? const Color(0xFF00E676) : Colors.white24,
                width: 0.6,
              ),
            ),
            child: Text(
              deviceName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.lilitaOne(
                color: isReal ? const Color(0xFF00E676) : Colors.white70,
                fontSize: 8.5,
              ),
            ),
          ),
        ],
      ],
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: isPlayer1
          ? [
              avatarWidget,
              const SizedBox(width: 5),
              Flexible(child: infoWidget),
            ]
          : [
              Flexible(child: infoWidget),
              const SizedBox(width: 5),
              avatarWidget,
            ],
    );
  }

  Widget _buildMiniDashes({required bool isPlayer1}) {
    final greenCount = isPlayer1 ? 5 : 2;
    final redCount = 7 - greenCount;
    Widget d(Color c) => Container(
      width: 4.5,
      height: 2.2,
      margin: const EdgeInsets.symmetric(horizontal: 0.8),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(1.5),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(greenCount, (_) => d(const Color(0xFF00E676))),
        ...List.generate(redCount, (_) => d(const Color(0xFFFF5252))),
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
          if (boardW > 0 && boardH > 0) {
            for (final p in pucks) {
              p.pos = Offset(p.pos.dx * w / boardW, p.pos.dy * h / boardH);
            }
          }
          boardW = w;
          boardH = h;
        }

        final puckW = w * 0.125;

        return Center(
          child: RepaintBoundary(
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
                    child: CustomPaint(painter: _BoardPainter(this)),
                  ),

                  for (final p in pucks)
                    Positioned(
                      left:
                          (p.pos.dx.isFinite ? p.pos.dx : boardW / 2) -
                          puckW / 2,
                      top:
                          (p.pos.dy.isFinite ? p.pos.dy : boardH / 2) -
                          puckW / 2,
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
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _handlePointerDown,
                      onPointerMove: _handlePointerMove,
                      onPointerUp: _handlePointerUp,
                      onPointerCancel: _handlePointerCancel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BoardPainter extends CustomPainter {
  final _OneVsOneGameScreenState game;
  _BoardPainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    try {
      _paintBoard(canvas, size);
    } catch (e) {
      debugPrint('Error painting board: $e');
    }
  }

  void _paintBoard(Canvas canvas, Size size) {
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

    for (final bar in game.getAngledBars()) {
      final a = bar.a;
      final b = bar.b;
      final t = bar.thickness;

      // Draw shadow underneath
      canvas.drawLine(
        a + const Offset(0, 3.5),
        b + const Offset(0, 3.5),
        Paint()
          ..color = const Color(0x66000000)
          ..strokeWidth = t
          ..strokeCap = StrokeCap.round,
      );

      // Draw dark wooden bottom base
      canvas.drawLine(
        a + const Offset(0, 1.5),
        b + const Offset(0, 1.5),
        Paint()
          ..color = const Color(0xFF702F0B)
          ..strokeWidth = t
          ..strokeCap = StrokeCap.round,
      );

      // Draw warm wooden top body
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = const Color(0xFFF38B28)
          ..strokeWidth = t * 0.88
          ..strokeCap = StrokeCap.round,
      );

      // Draw highlight ridge
      canvas.drawLine(
        a - const Offset(0, 1.2),
        b - const Offset(0, 1.2),
        Paint()
          ..color = const Color(0xFFFFD49E)
          ..strokeWidth = t * 0.32
          ..strokeCap = StrokeCap.round,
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
    if (dragged != null &&
        start != null &&
        curr != null &&
        dragged.pos.dx.isFinite &&
        dragged.pos.dy.isFinite &&
        start.dx.isFinite &&
        start.dy.isFinite &&
        curr.dx.isFinite &&
        curr.dy.isFinite) {
      final pull = start - curr;
      if (pull.distance > 8 && pull.direction.isFinite) {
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
  bool shouldRepaint(covariant _BoardPainter oldDelegate) => true;
}
