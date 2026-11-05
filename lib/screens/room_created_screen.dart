import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/gameplay_tutorial_screen.dart';
import 'package:puckarena/screens/coin_shop_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:puckarena/services/user_manager.dart';

class RoomCreatedScreen extends StatefulWidget {
  final String roomCode;
  final String roomName;
  final int entryFee;
  final int rounds;

  const RoomCreatedScreen({
    super.key,
    this.roomCode = 'AB7K3',
    this.roomName = '',
    this.entryFee = 100,
    this.rounds = 1,
  });

  @override
  State<RoomCreatedScreen> createState() => _RoomCreatedScreenState();
}

class _RoomCreatedScreenState extends State<RoomCreatedScreen> {
  StreamSubscription<DatabaseEvent>? _roomSubscription;
  StreamSubscription<DocumentSnapshot>? _firestoreSubscription;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _listenToRoom();
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    _firestoreSubscription?.cancel();
    super.dispose();
  }

  void _onGuestJoined(String guestName) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    HapticFeedback.heavyImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$guestName joined! Entering Arena...',
          style: GoogleFonts.lilitaOne(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF34C759),
        duration: const Duration(milliseconds: 1400),
      ),
    );

    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => GameplayTutorialScreen(
            roomCode: widget.roomCode,
            entryFee: widget.entryFee,
            roundNumber: widget.rounds,
            player1Name: UserManager.username,
            player2Name: guestName,
            player1Image: UserManager.profileImage,
          ),
        ),
      );
    });
  }

  void _listenToRoom() {
    try {
      final ref = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
      _roomSubscription = ref.onValue.listen((event) {
        if (!mounted || _hasNavigated) return;
        final val = event.snapshot.value;
        if (val is Map) {
          final guestId = val['guestId'];
          final status = val['status'];
          final guestName = (val['guestName'] as String?) ?? 'Friend';

          if (guestId != null && (status == 'ready' || status == 'playing')) {
            _onGuestJoined(guestName);
          }
        }
      }, onError: (err) {
        debugPrint('Realtime DB Room listener error: $err');
      });
    } catch (e) {
      debugPrint('Realtime DB listener setup error: $e');
    }

    try {
      _firestoreSubscription = FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomCode)
          .snapshots()
          .listen((snapshot) {
        if (!mounted || _hasNavigated) return;
        if (snapshot.exists && snapshot.data() != null) {
          final data = snapshot.data()!;
          final guestId = data['guestId'];
          final status = data['status'];
          final guestName = (data['guestName'] as String?) ?? 'Friend';

          if (guestId != null && (status == 'ready' || status == 'playing')) {
            _onGuestJoined(guestName);
          }
        }
      }, onError: (err) {
        debugPrint('Firestore room listener error: $err');
      });
    } catch (e) {
      debugPrint('Firestore listener setup error: $e');
    }
  }

  Future<void> _cancelRoom() async {
    _roomSubscription?.cancel();
    _firestoreSubscription?.cancel();
    try {
      await FirebaseDatabase.instance.ref('rooms/${widget.roomCode}').update({
        'status': 'cancelled',
      });
    } catch (_) {}
    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomCode)
          .update({'status': 'cancelled'});
    } catch (_) {}
    if (mounted) Navigator.pop(context);
  }

  Widget buildProfileAvatar() {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF2CB4E8), width: 2.5),
        boxShadow: const [
          BoxShadow(color: Color(0x4D2CB4E8), blurRadius: 8, spreadRadius: 1),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/person.png',
          width: 46,
          height: 46,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.person, color: Colors.white, size: 26);
          },
        ),
      ),
    );
  }

  Widget buildCoinBalance() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        CoinShopScreen.navigate(context, coins: CoinManager.coins);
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
                          fontSize: 15,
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
                width: 34,
                height: 36,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.monetization_on,
                    color: Colors.amber,
                    size: 28,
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
    return Container(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        buildProfileAvatar(),
                        buildCoinBalance(),
                        buildSettingsButton(),
                      ],
                    ),
                  ),

                  SizedBox(
                    height: 141,
                    width: 274,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/privateroom.png',
                          width: 274,
                          height: 141,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox.shrink();
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 36),
                          child: Text(
                            'ROOM CREATED',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lilitaOne(
                              fontSize: 26,
                              color: Colors.white,
                              letterSpacing: 1.2,
                              shadows: const [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 4),

                  SizedBox(
                    width: 378,
                    height: 464,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/create.png',
                          width: 378,
                          height: 464,
                          fit: BoxFit.fill,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFE2CA),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFF6B4527),
                                  width: 6,
                                ),
                              ),
                            );
                          },
                        ),

                        Positioned(
                          top: 75,
                          left: 24,
                          right: 24,
                          bottom: 80,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Text(
                                'SHARE THIS CODE WITH YOUR FRIEND TO JOIN',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lilitaOne(
                                  fontSize: 12.5,
                                  color: const Color(0xFF683516),
                                  letterSpacing: 0.6,
                                ),
                              ),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 160,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFBF2E9),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFDFC6A8),
                                        width: 1.5,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      widget.roomCode,
                                      style: GoogleFonts.lilitaOne(
                                        fontSize: 24,
                                        color: const Color(0xFF352216),
                                        letterSpacing: 3.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      Clipboard.setData(
                                        ClipboardData(text: widget.roomCode),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Room code copied to clipboard!',
                                          ),
                                          duration: Duration(seconds: 1),
                                          backgroundColor: Color(0xFF2898EE),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2898EE),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFF1462A5),
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.25,
                                            ),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.copy_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              Container(
                                width: 122,
                                height: 122,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF6B4527),
                                    width: 2.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/images/qr_code.png',
                                  fit: BoxFit.contain,

                                ),
                              ),

                              Text(
                                'SCAN THIS QR CODE TO ENTER THE GAME',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lilitaOne(
                                  fontSize: 11,
                                  color: const Color(0xFF8E4A22),
                                  letterSpacing: 0.5,
                                ),
                              ),

                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x33000000),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFF82D724),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF82D724),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'WAITING FOR FRIEND TO JOIN...',
                                      style: GoogleFonts.lilitaOne(
                                        fontSize: 11,
                                        color: const Color(0xFF82D724),
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              GestureDetector(
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(text: widget.roomCode),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Room code ${widget.roomCode} copied to share!',
                                        style: GoogleFonts.lilitaOne(
                                          color: Colors.white,
                                        ),
                                      ),
                                      duration: const Duration(seconds: 1),
                                      backgroundColor: const Color(0xFF2898EE),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 168,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF691FAF),
                                        Color(0xFF691FAF),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF53139A),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.25),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.share,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'SHARE',
                                        style: GoogleFonts.lilitaOne(
                                          fontSize: 18,
                                          color: Colors.white,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Positioned(
                          bottom: 20,
                          child: GestureDetector(
                            onTap: _cancelRoom,
                            child: Container(
                              width: 158,
                              height: 56,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE53B52),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF000000),

                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.35),
                                    blurRadius: 5,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'CANCEL ROOM',
                                style: GoogleFonts.lilitaOne(
                                  fontSize: 18,
                                  color: Colors.white,
                                  letterSpacing: 1.2,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 2,
                                      offset: Offset(0, 1),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
