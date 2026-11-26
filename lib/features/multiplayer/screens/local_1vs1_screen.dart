import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/sound_service.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/services/lan_multiplayer_service.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';
import 'package:puckarena/features/ranked/screens/ranked_game_ready_screen.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';

class Local1vs1Screen extends StatefulWidget {
  final int roundNumber;
  final int totalRounds;

  const Local1vs1Screen({
    super.key,
    this.roundNumber = 1,
    this.totalRounds = 1,
  });

  @override
  State<Local1vs1Screen> createState() => _Local1vs1ScreenState();
}

class _Local1vs1ScreenState extends State<Local1vs1Screen>
    with SingleTickerProviderStateMixin {
  Uint8List? profileImage;
  final ImagePicker picker = ImagePicker();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  int _dotCount = 3;
  Timer? _dotTimer;
  Timer? _searchTimer;
  Timer? _transitionTimer;

  bool _opponentFound = false;
  String _myDeviceName = 'My Device';
  String _opponentName = 'Opponent';
  String _opponentDevice = 'Nearby Device';
  bool _isRealDevice = false;

  final List<String> _sampleOpponentDevices = [
    "Alex's iPhone 15 Pro",
    "OnePlus 12 (Direct)",
    "Samsung Galaxy S24 Ultra",
    "David's Pixel 8 Pro",
    "iPad Air (Nearby)",
    "Xiaomi 14 Local",
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    profileImage = UserManager.profileImage;
    _initDeviceName();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Animated dots for searching
    _dotTimer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (mounted && !_opponentFound) {
        setState(() {
          _dotCount = (_dotCount % 4) + 1;
        });
      }
    });

    _startLocalDiscovery();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    LanMultiplayerService.instance.discoveredDevicesNotifier.removeListener(
      _onDiscoveredDeviceChanged,
    );
    LanMultiplayerService.instance.connectedDeviceNotifier.removeListener(
      _onConnectedDeviceChanged,
    );
    _pulseController.dispose();
    _dotTimer?.cancel();
    _searchTimer?.cancel();
    _transitionTimer?.cancel();
    if (!_opponentFound || !_isRealDevice) {
      LanMultiplayerService.instance.stopAll();
    }
    super.dispose();
  }

  void _initDeviceName() async {
    final dev = await LanMultiplayerService.instance.getDeviceName();
    if (mounted) {
      setState(() {
        _myDeviceName = dev;
      });
    }
  }

  void _startLocalDiscovery() async {
    // 1. Fully reset state & stop prior sockets so opening 2nd time is instant
    await LanMultiplayerService.instance.stopAll();
    if (!mounted) return;

    setState(() {
      _opponentFound = false;
    });

    // 2. Start Mini Militia Hotspot / Wi-Fi peer discovery & hosting
    await LanMultiplayerService.instance.startDiscovery(entryFee: 100);
    final room = 'LOCAL_${DateTime.now().millisecondsSinceEpoch}';
    await LanMultiplayerService.instance.startHosting(
      roomCode: room,
      entryFee: 100,
    );

    if (!mounted) return;

    LanMultiplayerService.instance.discoveredDevicesNotifier.addListener(
      _onDiscoveredDeviceChanged,
    );
    LanMultiplayerService.instance.connectedDeviceNotifier.addListener(
      _onConnectedDeviceChanged,
    );

    // Immediate check if a peer was discovered right away
    _onDiscoveredDeviceChanged();
    _onConnectedDeviceChanged();

    // 3. Fallback auto-match: If no real peer is on the same Wi-Fi / Hotspot within 4.5s,
    // match smoothly so the screen doesn't get stuck scanning forever!
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 4500), () {
      if (mounted && !_opponentFound) {
        final rand = math.Random();
        final dev =
            _sampleOpponentDevices[rand.nextInt(_sampleOpponentDevices.length)];
        _matchWithOpponent(dev, isReal: false);
      }
    });
  }

  void _onDiscoveredDeviceChanged() {
    if (!mounted || _opponentFound) return;
    final devices =
        LanMultiplayerService.instance.discoveredDevicesNotifier.value;
    if (devices.isNotEmpty) {
      final dev = devices.first;
      LanMultiplayerService.instance.connectToDevice(dev).then((success) {
        if (success && mounted && !_opponentFound) {
          _matchWithOpponent(
            dev.deviceName,
            isReal: true,
            hostName: dev.hostName,
          );
        }
      });
    }
  }

  void _onConnectedDeviceChanged() {
    if (!mounted || _opponentFound) return;
    final dev = LanMultiplayerService.instance.connectedDeviceNotifier.value;
    if (dev != null) {
      _matchWithOpponent(dev.deviceName, isReal: true, hostName: dev.hostName);
    }
  }

  void _matchWithOpponent(
    String opponentDeviceName, {
    bool isReal = false,
    String? hostName,
  }) {
    if (_opponentFound || !mounted) return;
    _searchTimer?.cancel();
    HapticFeedback.heavyImpact();
    try {
      SoundService.instance.playWin();
    } catch (_) {}

    final String realOpponentName = (hostName != null &&
            hostName.isNotEmpty &&
            hostName != 'CRAZY_SHOOTER' &&
            hostName != 'REAL_PLAYER' &&
            hostName != 'Opponent')
        ? hostName
        : (opponentDeviceName.isNotEmpty ? opponentDeviceName : 'Nearby Device');

    setState(() {
      _opponentFound = true;
      _opponentName = realOpponentName;
      _opponentDevice = opponentDeviceName;
      _isRealDevice = isReal;
    });

    final String myRealName = (_myDeviceName.isNotEmpty &&
            _myDeviceName != 'My Device' &&
            _myDeviceName != 'Mobile Device')
        ? _myDeviceName
        : (UserManager.username.isNotEmpty ? UserManager.username : 'My Device');

    _transitionTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => RankedGameReadyScreen(
            roomCode: LanMultiplayerService.instance.currentRoomCode.isNotEmpty
                ? LanMultiplayerService.instance.currentRoomCode
                : 'LOCAL_${DateTime.now().millisecondsSinceEpoch}',
            entryFee: 100,
            player1Name: myRealName,
            player2Name: realOpponentName,
            player1Image: profileImage ?? UserManager.profileImage,
            player1DeviceName: _myDeviceName,
            player2DeviceName: _opponentDevice,
            isRealDevice: isReal,
            isHost: LanMultiplayerService.instance.isHost,
            roundNumber: widget.roundNumber,
            totalRounds: widget.totalRounds,
            title: 'RANKED GAME',
          ),
        ),
      );
    });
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
        UserManager.profileImageNotifier.value = bytes;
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
                style: GoogleFonts.jersey25(
                  color: Colors.white,
                  fontSize: 22,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x3382D724),
                  child: Icon(Icons.photo_library, color: Color(0xFF82D724)),
                ),
                title: Text(
                  'Choose from Gallery',
                  style: GoogleFonts.jersey25(
                    color: Colors.white,
                    fontSize: 18,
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
                title: Text(
                  'Take a Photo',
                  style: GoogleFonts.jersey25(
                    color: Colors.white,
                    fontSize: 18,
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

  Widget buildBackButton() {
    return GameCircleBackButton(
      onTap: () {
        _searchTimer?.cancel();
        _transitionTimer?.cancel();
        _dotTimer?.cancel();
        LanMultiplayerService.instance.stopAll();
        Navigator.pop(context);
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
                        style: GoogleFonts.jersey25(
                          color: Colors.white,
                          fontSize: 18,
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
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SettingsScreen()),
        );
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0x73000000),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: Center(
          child: Image.asset(
            'assets/images/settings.png',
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
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0xFF28B6F6), Color(0xFF0288D1)],
                ),
                border: Border.all(color: const Color(0xFF00C3FF), width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x9900C3FF),
                    blurRadius: 18,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: ClipOval(
                child: avatarImage != null
                    ? Image.memory(
                        avatarImage,
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                      )
                    : Image.asset(
                        'assets/images/player1_avatar.png',
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/images/person.png',
                            width: 96,
                            height: 96,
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
                  horizontal: 16,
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
                        UserManager.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.jersey25(
                          color: const Color(0xFF212B36),
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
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
                size: 12,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Text(
                  _myDeviceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lilitaOne(
                    color: Colors.white,
                    fontSize: 11,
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
              width: 96,
              height: 96,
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
            'SCANNING FOR NEARBY DEVICES...',
            textAlign: TextAlign.center,
            style: GoogleFonts.jersey25(
              color: Colors.white,
              fontSize: 22,
              letterSpacing: 1.0,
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
                      onTap: () {
                        LanMultiplayerService.instance.connectToDevice(d).then((
                          success,
                        ) {
                          if (success && mounted && !_opponentFound) {
                            _matchWithOpponent(
                              d.deviceName,
                              isReal: true,
                              hostName: d.hostName,
                            );
                          }
                        });
                      },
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
                                'BATTLE',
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
          GestureDetector(
            onTap: () {
              final rand = math.Random();
              final dev =
                  _sampleOpponentDevices[rand.nextInt(
                    _sampleOpponentDevices.length,
                  )];
              _matchWithOpponent(dev, isReal: false);
            },
            child: Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.smart_toy_outlined,
                    color: Colors.white70,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'PRACTICE ALONE (TEST VS AI)',
                    style: GoogleFonts.lilitaOne(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/vs.png',
          width: 150,
          height: 96,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Text(
              'VS',
              style: GoogleFonts.jersey25(
                fontSize: 72,
                color: const Color(0xFFFFE14D),
                letterSpacing: 4,
                shadows: const [
                  Shadow(
                    color: Color(0xFF00B0FF),
                    blurRadius: 14,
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
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [Color(0xFFFF4081), Color(0xFFC2185B)],
                ),
                border: Border.all(color: const Color(0xFFFF2E93), width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99FF2E93),
                    blurRadius: 18,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/player2_avatar.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 52,
                    );
                  },
                ),
              ),
            ),
            Positioned(
              bottom: -14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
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
                        style: GoogleFonts.jersey25(
                          color: const Color(0xFF212B36),
                          fontSize: 16,
                          letterSpacing: _opponentFound ? 0.5 : 2.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        _searchTimer?.cancel();
        _transitionTimer?.cancel();
        LanMultiplayerService.instance.stopAll();
      },
      child: Scaffold(
        extendBody: false,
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
                            buildBackButton(),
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
                      padding: const EdgeInsets.only(bottom: 24),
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
