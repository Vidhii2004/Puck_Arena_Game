import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/features/ranked/screens/ranked_game_ready_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/services/lan_multiplayer_service.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

typedef PlayOnline1vs1Screen = RankMatchFinderScreen;

class RankMatchFinderScreen extends StatefulWidget {
  final String? roomCode;
  final int entryFee;
  final bool feeAlreadyDeducted;
  final int roundNumber;
  final int totalRounds;
  final String? title;

  const RankMatchFinderScreen({
    super.key,
    this.roomCode,
    this.entryFee = 100,
    this.feeAlreadyDeducted = false,
    this.roundNumber = 1,
    this.totalRounds = 1,
    this.title,
  });

  @override
  State<RankMatchFinderScreen> createState() => _RankMatchFinderScreenState();
}

class _RankMatchFinderScreenState extends State<RankMatchFinderScreen>
    with SingleTickerProviderStateMixin {
  Uint8List? profileImage;
  final ImagePicker picker = ImagePicker();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  int _dotCount = 3;
  Timer? _dotTimer;
  Timer? _fallbackBotTimer;
  Timer? _transitionTimer;

  bool _opponentFound = false;
  String _opponentName = '';
  int _opponentTrophies = 450;
  String? _activeMatchId;

  String _myDeviceName = 'My Device';
  String _opponentDeviceName = 'Nearby Device';
  bool _isRealDevice = false;
  VoidCallback? _lanDiscoveredListener;
  VoidCallback? _lanConnectedListener;

  StreamSubscription<DatabaseEvent>? _queueSubscription;
  StreamSubscription<DocumentSnapshot>? _firestoreQueueSubscription;

  late final String myUid;
  late final String myName;
  late final int myTrophies;
  late final int myBracket;

  @override
  void initState() {
    super.initState();

    myUid = UserManager.uid.isNotEmpty
        ? UserManager.uid
        : 'player_${DateTime.now().millisecondsSinceEpoch}';
    myName = UserManager.username;
    myTrophies = UserManager.trophies;
    myBracket = myTrophies ~/ 500;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _dotTimer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (mounted && !_opponentFound) {
        setState(() {
          _dotCount = (_dotCount % 6) + 1;
        });
      }
    });

    _initLanDiscovery();
    _startMatchmaking();
  }

  void _initLanDiscovery() async {
    final devName = await LanMultiplayerService.instance.getDeviceName();
    if (mounted) {
      setState(() {
        _myDeviceName = devName;
      });
    }

    // Start discovery and hosting on local Wi-Fi / Hotspot (Mini Militia mode)
    await LanMultiplayerService.instance.startDiscovery(
      entryFee: widget.entryFee,
    );
    final room = 'LAN_${DateTime.now().millisecondsSinceEpoch}';
    await LanMultiplayerService.instance.startHosting(
      roomCode: room,
      entryFee: widget.entryFee,
    );

    // If another device on the hotspot / Wi-Fi is already hosting
    _lanDiscoveredListener = () {
      if (!mounted || _opponentFound) return;
      final devices =
          LanMultiplayerService.instance.discoveredDevicesNotifier.value;
      if (devices.isNotEmpty) {
        final device = devices.first;
        _connectAndMatchWithRealDevice(device);
      }
    };
    LanMultiplayerService.instance.discoveredDevicesNotifier.addListener(
      _lanDiscoveredListener!,
    );

    // If another device connected to our host
    _lanConnectedListener = () {
      if (!mounted || _opponentFound) return;
      final connected =
          LanMultiplayerService.instance.connectedDeviceNotifier.value;
      if (connected != null) {
        _onMatchFound(
          connected.hostName,
          connected.trophies,
          connected.roomCode,
          opponentDeviceName: connected.deviceName,
          isRealDevice: true,
        );
      }
    };
    LanMultiplayerService.instance.connectedDeviceNotifier.addListener(
      _lanConnectedListener!,
    );
  }

  Future<void> _connectAndMatchWithRealDevice(LanDevice device) async {
    if (_opponentFound) return;
    _opponentDeviceName = device.deviceName;
    _isRealDevice = true;

    final success = await LanMultiplayerService.instance.connectToDevice(
      device,
    );
    if (success && mounted && !_opponentFound) {
      _onMatchFound(
        device.hostName,
        device.trophies,
        device.roomCode,
        opponentDeviceName: device.deviceName,
        isRealDevice: true,
      );
    }
  }

  @override
  void dispose() {
    if (_lanDiscoveredListener != null) {
      LanMultiplayerService.instance.discoveredDevicesNotifier.removeListener(
        _lanDiscoveredListener!,
      );
    }
    if (_lanConnectedListener != null) {
      LanMultiplayerService.instance.connectedDeviceNotifier.removeListener(
        _lanConnectedListener!,
      );
    }
    _cleanQueue();
    if (!_opponentFound || !_isRealDevice) {
      LanMultiplayerService.instance.stopAll();
    }
    _pulseController.dispose();
    _dotTimer?.cancel();
    _fallbackBotTimer?.cancel();
    _transitionTimer?.cancel();
    super.dispose();
  }

  void _cleanQueue() {
    _queueSubscription?.cancel();
    _firestoreQueueSubscription?.cancel();
    try {
      FirebaseDatabase.instance.ref('matchmaking_queue/$myUid').remove();
    } catch (_) {}
    try {
      FirebaseFirestore.instance
          .collection('matchmaking_queue')
          .doc(myUid)
          .delete();
    } catch (_) {}
  }

  Future<void> _startMatchmaking() async {
    if (!widget.feeAlreadyDeducted && CoinManager.coins < widget.entryFee) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Not enough coins! Need ${widget.entryFee} coins.',
              style: GoogleFonts.lilitaOne(color: Colors.white),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
        Navigator.pop(context);
      }
      return;
    }
    try {
      final queueRef = FirebaseDatabase.instance.ref('matchmaking_queue');
      final snapshot = await queueRef.get();

      String? matchedOpponentId;
      String? matchedOpponentName;
      String? matchedOpponentDevice;
      int matchedOpponentTrophies = myTrophies;

      if (snapshot.exists && snapshot.value is Map) {
        final queueData = Map<dynamic, dynamic>.from(snapshot.value as Map);
        for (final entry in queueData.entries) {
          final oppUid = entry.key.toString();
          if (oppUid == myUid) continue;

          final oppData = Map<dynamic, dynamic>.from(entry.value as Map);
          if (oppData['matchId'] != null) continue;

          final oppTrophies = (oppData['trophies'] as num?)?.toInt() ?? 450;
          final diff = (oppTrophies - myTrophies).abs();

          if (diff <= 400 || (oppTrophies ~/ 500) == myBracket) {
            matchedOpponentId = oppUid;
            matchedOpponentName = (oppData['name'] as String?) ?? 'CHALLENGER';
            matchedOpponentDevice =
                (oppData['deviceName'] as String?) ?? 'Real Device';
            matchedOpponentTrophies = oppTrophies;
            break;
          }
        }
      }

      if (matchedOpponentId != null) {
        final matchId = 'ranked_${DateTime.now().millisecondsSinceEpoch}';
        _activeMatchId = matchId;

        await FirebaseDatabase.instance.ref('matches/$matchId').set({
          'matchId': matchId,
          'player1Id': matchedOpponentId,
          'player1Name': matchedOpponentName,
          'player1Trophies': matchedOpponentTrophies,
          'player1DeviceName': matchedOpponentDevice,
          'player2Id': myUid,
          'player2Name': myName,
          'player2Trophies': myTrophies,
          'player2DeviceName': _myDeviceName,
          'entryFee': widget.entryFee,
          'status': 'matched',
          'createdAt': ServerValue.timestamp,
        });

        await queueRef.child(matchedOpponentId).update({
          'matchId': matchId,
          'opponentName': myName,
          'opponentTrophies': myTrophies,
          'opponentDeviceName': _myDeviceName,
        });

        _onMatchFound(
          matchedOpponentName!,
          matchedOpponentTrophies,
          matchId,
          opponentDeviceName: matchedOpponentDevice,
          isRealDevice: true,
        );
        return;
      }

      await queueRef.child(myUid).set({
        'uid': myUid,
        'name': myName,
        'deviceName': _myDeviceName,
        'trophies': myTrophies,
        'bracket': myBracket,
        'entryFee': widget.entryFee,
        'matchId': null,
        'joinedAt': ServerValue.timestamp,
      });

      try {
        await queueRef.child(myUid).onDisconnect().remove();
      } catch (_) {}

      _queueSubscription = queueRef.child(myUid).onValue.listen((event) {
        if (!mounted || _opponentFound) return;
        final data = event.snapshot.value;
        if (data is Map && data['matchId'] != null) {
          final matchId = data['matchId'].toString();
          final oppName = (data['opponentName'] as String?) ?? 'OPPONENT';
          final oppDevice =
              (data['opponentDeviceName'] as String?) ?? 'Real Device';
          final oppTrophies =
              (data['opponentTrophies'] as num?)?.toInt() ?? myTrophies;
          _onMatchFound(
            oppName,
            oppTrophies,
            matchId,
            opponentDeviceName: oppDevice,
            isRealDevice: true,
          );
        }
      });
    } catch (e) {
      debugPrint('Realtime DB queue error, using Firestore fallback: $e');
      _startFirestoreMatchmaking();
    }

    _fallbackBotTimer = Timer(const Duration(seconds: 16), () {
      if (mounted && !_opponentFound) {
        _pairWithBracketChallenger();
      }
    });
  }

  Future<void> _startFirestoreMatchmaking() async {
    try {
      final queueRef = FirebaseFirestore.instance.collection(
        'matchmaking_queue',
      );
      final snapshot = await queueRef
          .where('matchId', isNull: true)
          .limit(10)
          .get();

      String? matchedOpponentId;
      String? matchedOpponentName;
      String? matchedOpponentDevice;
      int matchedOpponentTrophies = myTrophies;

      for (final doc in snapshot.docs) {
        if (doc.id == myUid) continue;
        final data = doc.data();
        final oppTrophies = (data['trophies'] as num?)?.toInt() ?? 450;
        final diff = (oppTrophies - myTrophies).abs();

        if (diff <= 400 || (oppTrophies ~/ 500) == myBracket) {
          matchedOpponentId = doc.id;
          matchedOpponentName = (data['name'] as String?) ?? 'CHALLENGER';
          matchedOpponentDevice =
              (data['deviceName'] as String?) ?? 'Real Device';
          matchedOpponentTrophies = oppTrophies;
          break;
        }
      }

      if (matchedOpponentId != null) {
        final matchId = 'ranked_${DateTime.now().millisecondsSinceEpoch}';
        _activeMatchId = matchId;
        await queueRef.doc(matchedOpponentId).update({
          'matchId': matchId,
          'opponentName': myName,
          'opponentTrophies': myTrophies,
          'opponentDeviceName': _myDeviceName,
        });
        _onMatchFound(
          matchedOpponentName!,
          matchedOpponentTrophies,
          matchId,
          opponentDeviceName: matchedOpponentDevice,
          isRealDevice: true,
        );
        return;
      }

      await queueRef.doc(myUid).set({
        'uid': myUid,
        'name': myName,
        'deviceName': _myDeviceName,
        'trophies': myTrophies,
        'bracket': myBracket,
        'entryFee': widget.entryFee,
        'matchId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _firestoreQueueSubscription = queueRef.doc(myUid).snapshots().listen((
        snap,
      ) {
        if (!mounted || _opponentFound) return;
        if (snap.exists && snap.data() != null) {
          final data = snap.data()!;
          if (data['matchId'] != null) {
            final matchId = data['matchId'].toString();
            final oppName = (data['opponentName'] as String?) ?? 'OPPONENT';
            final oppDevice =
                (data['opponentDeviceName'] as String?) ?? 'Real Device';
            final oppTrophies =
                (data['opponentTrophies'] as num?)?.toInt() ?? myTrophies;
            _onMatchFound(
              oppName,
              oppTrophies,
              matchId,
              opponentDeviceName: oppDevice,
              isRealDevice: true,
            );
          }
        }
      });
    } catch (e) {
      debugPrint('Firestore queue fallback error: $e');
    }
  }

  void _pairWithBracketChallenger() {
    final random = math.Random();
    const botNames = [
      'QUESTANURIA',
      'SHADOW_PUCK',
      'TITAN_STRIKER',
      'CYBER_VIPER',
      'FROST_BLADE',
      'NIGHT_HAWK',
    ];
    final botName = botNames[random.nextInt(botNames.length)];
    final offset = (random.nextInt(50) - 20);
    final botTrophies = (myTrophies + offset).clamp(100, 5000);
    final matchId = 'ranked_match_${DateTime.now().millisecondsSinceEpoch}';

    _onMatchFound(botName, botTrophies, matchId);
  }

  String _generateRivalDevice(String name) {
    const devices = [
      'Samsung Galaxy S24 Ultra',
      'iPhone 15 Pro Max',
      'OnePlus 12 (Direct)',
      'Google Pixel 8 Pro',
      'Xiaomi 14 Pro',
      'Asus ROG Phone 8',
    ];
    final hash = name.codeUnits.fold(0, (a, b) => a + b);
    return devices[hash % devices.length];
  }

  void _onMatchFound(
    String opponentName,
    int opponentTrophies,
    String matchId, {
    String? opponentDeviceName,
    bool isRealDevice = false,
  }) {
    if (_opponentFound || !mounted) return;

    if (_lanDiscoveredListener != null) {
      LanMultiplayerService.instance.discoveredDevicesNotifier.removeListener(
        _lanDiscoveredListener!,
      );
    }
    if (_lanConnectedListener != null) {
      LanMultiplayerService.instance.connectedDeviceNotifier.removeListener(
        _lanConnectedListener!,
      );
    }

    _dotTimer?.cancel();
    _fallbackBotTimer?.cancel();
    _queueSubscription?.cancel();
    _firestoreQueueSubscription?.cancel();
    _pulseController.stop();

    _cleanQueue();

    if (widget.entryFee > 0 && !widget.feeAlreadyDeducted) {
      CoinManager.spendCoins(widget.entryFee);
    }

    HapticFeedback.heavyImpact();

    final devName =
        opponentDeviceName ??
        (isRealDevice
            ? 'Real Mobile Device'
            : _generateRivalDevice(opponentName));

    setState(() {
      _opponentFound = true;
      _opponentName = opponentName;
      _opponentTrophies = opponentTrophies;
      _activeMatchId = matchId;
      _isRealDevice = isRealDevice;
      _opponentDeviceName = devName;
    });

    _transitionTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => RankedGameReadyScreen(
            roomCode: matchId,
            entryFee: widget.entryFee,
            player1Name: myName,
            player2Name: opponentName,
            player1Image: profileImage ?? UserManager.profileImage,
            player1DeviceName: _myDeviceName,
            player2DeviceName: _opponentDeviceName,
            isRealDevice: _isRealDevice,
            roundNumber: widget.roundNumber,
            totalRounds: widget.totalRounds,
            title: widget.title,
          ),
        ),
      );
    });
  }

  String _getBracketName(int bracket) {
    switch (bracket) {
      case 0:
        return 'ROOKIE';
      case 1:
        return 'BRONZE';
      case 2:
        return 'SILVER';
      case 3:
        return 'GOLD';
      default:
        return 'MASTER';
    }
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          profileImage = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E2230),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Change Profile Picture',
                style: GoogleFonts.lilitaOne(
                  color: Colors.white,
                  fontSize: 20,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x3382D724),
                  child: Icon(Icons.photo_library, color: Color(0xFF82D724)),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x3335A7FF),
                  child: Icon(Icons.camera_alt, color: Color(0xFF35A7FF)),
                ),
                title: const Text(
                  'Take a Photo',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget buildTopProfileAvatar() {
    return GestureDetector(
      onTap: showImageOptions,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2CB4E8), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x4D2CB4E8), blurRadius: 6, spreadRadius: 1),
          ],
        ),
        child: ClipOval(
          child: profileImage != null
              ? Image.memory(
                  profileImage!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                )
              : Image.asset(
                  'assets/images/person.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 26,
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget buildCoinBalance() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        CoinShopScreen.navigate(
          context,
          coins: CoinManager.coins,
          profileImage: profileImage,
        );
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 38,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 16),
              height: 28,
              padding: const EdgeInsets.only(left: 22, right: 8),
              decoration: BoxDecoration(
                color: const Color(0x73000000),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: CoinManager.coinsNotifier,
                    builder: (context, currentCoins, _) {
                      return Text(
                        '$currentCoins',
                        style: GoogleFonts.lilitaOne(
                          color: Colors.white,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      color: const Color(0xFF82D724),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Center(
                      child: Image.asset(
                        'assets/images/plus.png',
                        width: 9,
                        height: 9,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 11,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              child: Image.asset(
                'assets/images/coin.png',
                width: 36,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.monetization_on,
                    color: Colors.amber,
                    size: 30,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSettingsButton() {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0x73000000),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: Center(
          child: Image.asset(
            'assets/images/setting.png',
            width: 20,
            height: 20,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.settings, color: Colors.white, size: 20);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer1() {
    final avatarImage = profileImage ?? UserManager.profileImage;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0xFF28B6F6), Color(0xFF0288D1)],
                ),
                border: Border.all(color: const Color(0xFF00C3FF), width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x9900C3FF),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipOval(
                child: avatarImage != null
                    ? Image.memory(
                        avatarImage,
                        width: 92,
                        height: 92,
                        fit: BoxFit.cover,
                      )
                    : Image.asset(
                        'assets/images/person.png',
                        width: 92,
                        height: 92,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/images/person.png',
                            width: 92,
                            height: 92,
                            fit: BoxFit.cover,
                          );
                        },
                      ),
              ),
            ),
            Positioned(
              bottom: -14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF2CB4E8),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        myName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lilitaOne(
                          color: const Color(0xFF212B36),
                          fontSize: 14,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      ' $myTrophies',
                      style: GoogleFonts.lilitaOne(
                        color: const Color(0xFFF59E0B),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0x3300C3FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF00C3FF), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.phone_android,
                color: Color(0xFF00C3FF),
                size: 11,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 105),
                child: Text(
                  _myDeviceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lilitaOne(
                    color: Colors.white,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCenter() {
    if (!_opponentFound) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: SizedBox(
              width: 92,
              height: 92,
              child: Image.asset(
                'assets/images/match_globe.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.public,
                    size: 80,
                    color: Color(0xFF2CB4E8),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'FINDING YOUR OPPONENT...',
            textAlign: TextAlign.center,
            style: GoogleFonts.lilitaOne(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 0.8,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          ValueListenableBuilder<List<LanDevice>>(
            valueListenable:
                LanMultiplayerService.instance.discoveredDevicesNotifier,
            builder: (context, devices, _) {
              if (devices.isEmpty || _opponentFound)
                return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: devices.map((d) {
                    return GestureDetector(
                      onTap: () => _connectAndMatchWithRealDevice(d),
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC133618),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFF00E676),
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x5500E676), blurRadius: 6),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_tethering,
                              color: Color(0xFF00E676),
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'REAL: ${d.deviceName} (${d.hostName})',
                              style: GoogleFonts.lilitaOne(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00E676),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'MATCH',
                                style: GoogleFonts.lilitaOne(
                                  color: Colors.black,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/vs.png',
          width: 140,
          height: 90,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Text(
              'VS',
              style: GoogleFonts.lilitaOne(
                fontSize: 68,
                color: const Color(0xFFFFE14D),
                letterSpacing: 4,
                shadows: const [
                  Shadow(
                    color: Color(0xFF00B0FF),
                    blurRadius: 12,
                    offset: Offset(0, 0),
                  ),
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPlayer2() {
    final dots = '.' * _dotCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0xFFFF4081), Color(0xFFC2185B)],
                ),
                border: Border.all(color: const Color(0xFFFF2E93), width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99FF2E93),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/player2_avatar.png',
                  width: 92,
                  height: 92,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 48,
                    );
                  },
                ),
              ),
            ),
            Positioned(
              bottom: -14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFFF2E93),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        _opponentFound ? _opponentName : dots,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lilitaOne(
                          color: const Color(0xFF212B36),
                          fontSize: 14,
                          letterSpacing: _opponentFound ? 0.7 : 2.0,
                        ),
                      ),
                    ),
                    if (_opponentFound) ...[
                      const SizedBox(width: 6),
                      Text(
                        '$_opponentTrophies',
                        style: GoogleFonts.lilitaOne(
                          color: const Color(0xFFF59E0B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        // Container(
        //   padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        //   decoration: BoxDecoration(
        //     color: _opponentFound
        //         ? (_isRealDevice ? const Color(0x3300E676) : const Color(0x33FF2E93))
        //         : const Color(0x33FFB300),
        //     borderRadius: BorderRadius.circular(12),
        //     border: Border.all(
        //       color: _opponentFound
        //           ? (_isRealDevice ? const Color(0xFF00E676) : const Color(0xFFFF2E93))
        //           : const Color(0xFFFFB300),
        //       width: 1,
        //     ),
        //   ),
        //   child: Row(
        //     mainAxisSize: MainAxisSize.min,
        //     children: [
        //       Icon(
        //         _opponentFound
        //             ? (_isRealDevice ? Icons.wifi_tethering : Icons.sports_esports)
        //             : Icons.wifi_find,
        //         color: _opponentFound
        //             ? (_isRealDevice ? const Color(0xFF00E676) : const Color(0xFFFF2E93))
        //             : const Color(0xFFFFB300),
        //         size: 11,
        //       ),
        //       const SizedBox(width: 4),
        //       ConstrainedBox(
        //         constraints: const BoxConstraints(maxWidth: 115),
        //         child: Text(
        //           _opponentFound
        //               ? (_isRealDevice ? 'REAL: $_opponentDeviceName' : _opponentDeviceName)
        //               : 'Scanning Hotspot/Wi-Fi...',
        //           maxLines: 1,
        //           overflow: TextOverflow.ellipsis,
        //           style: GoogleFonts.lilitaOne(
        //             color: _opponentFound
        //                 ? (_isRealDevice ? const Color(0xFF00E676) : Colors.white)
        //                 : const Color(0xFFFFB300),
        //             fontSize: 10,
        //           ),
        //         ),
        //       ),
        //     ],
        //   ),
        // ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        _cleanQueue();
      },
      child: Scaffold(
        extendBody: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/bgimage.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: const Color(0xFF2C1E14));
              },
            ),

            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const GameCircleBackButton(),
                            const SizedBox(width: 8),
                            buildTopProfileAvatar(),
                          ],
                        ),
                        buildCoinBalance(),
                        buildSettingsButton(),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildPlayer1(),

                          _buildCenter(),

                          _buildPlayer2(),
                        ],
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
}
