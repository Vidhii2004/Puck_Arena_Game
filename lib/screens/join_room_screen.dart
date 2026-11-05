import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:puckarena/screens/settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/screens/gameplay_tutorial_screen.dart';
import 'package:puckarena/screens/play_online_1vs1_screen.dart';
import 'package:puckarena/screens/coin_shop_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:puckarena/services/user_manager.dart';

class JoinRoomScreen extends StatefulWidget {
  final String? initialCode;

  const JoinRoomScreen({super.key, this.initialCode});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  Uint8List? get profileImage => UserManager.profileImage;
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    UserManager.profileImageNotifier.addListener(_onProfileChanged);
    if (widget.initialCode != null && widget.initialCode!.isNotEmpty) {
      _codeController.text = widget.initialCode!.toUpperCase();
    }
  }

  @override
  void dispose() {
    UserManager.profileImageNotifier.removeListener(_onProfileChanged);
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onProfileChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _joinRoom([String? code]) async {
    if (_isJoining) return;

    final enteredCode = (code ?? _codeController.text).trim().toUpperCase();

    if (enteredCode.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter valid room code',
            style: GoogleFonts.lilitaOne(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFC62828),
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    setState(() {
      _isJoining = true;
    });

    try {
      Map<dynamic, dynamic>? roomData;
      bool isRealtimeDb = false;

      try {
        final roomRef = FirebaseDatabase.instance.ref('rooms/$enteredCode');
        final snapshot = await roomRef.get();
        if (snapshot.exists && snapshot.value != null) {
          roomData = Map<dynamic, dynamic>.from(snapshot.value as Map);
          isRealtimeDb = true;
        }
      } catch (e) {
        debugPrint('Realtime DB get room failed, trying Firestore: $e');
      }

      if (roomData == null) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('rooms')
              .doc(enteredCode)
              .get();
          if (doc.exists && doc.data() != null) {
            roomData = doc.data()!;
            isRealtimeDb = false;
          }
        } catch (e) {
          debugPrint('Firestore get room error: $e');
        }
      }

      if (roomData == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Room "$enteredCode" not found! Check code.',
                style: GoogleFonts.lilitaOne(color: Colors.white),
              ),
              backgroundColor: const Color(0xFFC62828),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      final status = roomData['status'] as String?;
      final existingGuest = roomData['guestId'] as String?;
      final myUid = UserManager.uid.isNotEmpty
          ? UserManager.uid
          : 'player_${DateTime.now().millisecondsSinceEpoch}';

      if (status == 'cancelled') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'This room was cancelled by host!',
                style: GoogleFonts.lilitaOne(color: Colors.white),
              ),
              backgroundColor: const Color(0xFFC62828),
            ),
          );
        }
        return;
      }

      if (existingGuest != null && existingGuest != myUid) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Room is already full!',
                style: GoogleFonts.lilitaOne(color: Colors.white),
              ),
              backgroundColor: const Color(0xFFC62828),
            ),
          );
        }
        return;
      }

      final entryFee = (roomData['entryFee'] as num?)?.toInt() ?? 100;
      final rounds = (roomData['rounds'] as num?)?.toInt() ?? 1;
      final hostName = (roomData['hostName'] as String?) ?? 'HOST_PLAYER';

      if (CoinManager.coins < entryFee) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Not enough coins! Room requires $entryFee coins.',
                style: GoogleFonts.lilitaOne(color: Colors.white),
              ),
              backgroundColor: const Color(0xFFC62828),
            ),
          );
        }
        return;
      }

      if (isRealtimeDb) {
        try {
          await FirebaseDatabase.instance.ref('rooms/$enteredCode').update({
            'guestId': myUid,
            'guestName': UserManager.username,
            'status': 'ready',
          });
        } catch (_) {}
      }
      try {
        await FirebaseFirestore.instance
            .collection('rooms')
            .doc(enteredCode)
            .set({
              'guestId': myUid,
              'guestName': UserManager.username,
              'status': 'ready',
            }, SetOptions(merge: true));
      } catch (_) {}

      HapticFeedback.heavyImpact();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Joined room $enteredCode! Launching Arena...',
            style: GoogleFonts.lilitaOne(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF34C759),
          duration: const Duration(seconds: 1),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => GameplayTutorialScreen(
            roomCode: enteredCode,
            entryFee: entryFee,
            roundNumber: rounds,
            player1Name: UserManager.username,
            player2Name: hostName,
            player1Image: profileImage,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error joining room in Realtime DB: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to join room: $e',
              style: GoogleFonts.lilitaOne(color: Colors.white),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isJoining = false;
        });
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        if (mounted) {
          await UserManager.setProfileImage(bytes);
        }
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

  void _showImageOptions() {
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
                  _pickImage(ImageSource.gallery);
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
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileAvatar() {
    return GestureDetector(
      onTap: _showImageOptions,
      child: Stack(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2CB4E8), width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D2CB4E8),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipOval(
              child: profileImage != null
                  ? Image.memory(
                      profileImage!,
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                    )
                  : Image.asset(
                      'assets/images/person.png',
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Color(0xFF82D724),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoinBalance() {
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
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 11,
                        ),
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
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.monetization_on,
                  color: Colors.amber,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsButton() {
    return GestureDetector(
      onTap: () => SettingsScreen.show(context),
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
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.settings, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildCodeInput() {
    final currentText = _codeController.text.toUpperCase();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => _focusNode.requestFocus(),
          child: Container(
            width: 215,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFBF2E9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFDFC6A8), width: 1.5),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final hasChar = index < currentText.length;
                    return Container(
                      width: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      child: hasChar
                          ? Text(
                              currentText[index],
                              style: GoogleFonts.lilitaOne(
                                fontSize: 23,
                                color: const Color(0xFF352216),
                              ),
                            )
                          : Container(
                              height: 3.5,
                              width: 20,
                              decoration: BoxDecoration(
                                color: const Color(0xFF352216),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                    );
                  }),
                ),
                Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _codeController,
                    focusNode: _focusNode,
                    maxLength: 5,
                    textCapitalization: TextCapitalization.characters,
                    keyboardType: TextInputType.text,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                      LengthLimitingTextInputFormatter(5),
                      UpperCaseTextFormatter(),
                    ],
                    onChanged: (val) {
                      setState(() {});
                    },
                    onSubmitted: (val) => _joinRoom(val),
                    decoration: const InputDecoration(
                      counterText: '',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (currentText.isNotEmpty) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: currentText));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Code $currentText copied!',
                    style: GoogleFonts.lilitaOne(color: Colors.white),
                  ),
                  backgroundColor: const Color(0xFF2898EE),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              width: 44,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2898EE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF1462A5), width: 2),
              ),
              child: const Icon(
                Icons.copy_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF2C1E14)),
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildProfileAvatar(),
                        _buildCoinBalance(),
                        _buildSettingsButton(),
                      ],
                    ),
                  ),

                  // Header
                  SizedBox(
                    height: 120,
                    width: 274,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/privateroom.png',
                          height: 120,
                          width: 274,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 28),
                          child: Text(
                            'JOIN ROOM',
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

                  const SizedBox(height: 12),
                  SizedBox(
                    width: 378,
                    height: 420, // reduced from 464
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/create.png',
                          width: 378,
                          height: 420,
                          fit: BoxFit.fill,
                          errorBuilder: (_, __, ___) {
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

                        // Inner Content – reduced top padding
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            32,
                            58,
                            32,
                            20,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ADD YOUR CODE HERE TO JOIN\nTHE PRIVATE ROOM',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lilitaOne(
                                  fontSize: 12.5,
                                  color: const Color(0xFF683516),
                                  letterSpacing: 0.6,
                                  height: 1.3,
                                ),
                              ),

                              const SizedBox(height: 8),

                              _buildCodeInput(),

                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () {
                                  if (_isJoining) return;

                                  _codeController.text = 'AB7K3';
                                  setState(() {});

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('QR Code Scanned: AB7K3'),
                                      backgroundColor: Color(0xFF2898EE),
                                      duration: Duration(milliseconds: 700),
                                    ),
                                  );

                                  Future.delayed(
                                    const Duration(milliseconds: 500),
                                    () {
                                      if (mounted) _joinRoom('AB7K3');
                                    },
                                  );
                                },
                                child: Container(
                                  width: 112,
                                  height: 112,
                                  padding: const EdgeInsets.all(8),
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
                                    errorBuilder: (_, __, ___) {
                                      return const Icon(
                                        Icons.qr_code_2,
                                        size: 78,
                                        color: Color(0xFF352216),
                                      );
                                    },
                                  ),
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                'SCAN THIS QR CODE TO ENTER THE GAME',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lilitaOne(
                                  fontSize: 11,
                                  color: const Color(0xFF8E4A22),
                                  letterSpacing: 0.5,
                                ),
                              ),

                              const SizedBox(height: 10),
                              // JOIN ROOM Button
                              GestureDetector(
                                onTap: _isJoining ? null : () => _joinRoom(),
                                child: Container(
                                  width: 158,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF34C759),
                                        Color(0xFF28C754),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF0F5A21),
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.28),
                                        blurRadius: 5,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: _isJoining
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          'JOIN ROOM',
                                          style: GoogleFonts.lilitaOne(
                                            fontSize: 19,
                                            color: Colors.white,
                                            letterSpacing: 1.4,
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

                              const SizedBox(height: 6),

                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 158,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE53B52),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF000000),
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.28),
                                        blurRadius: 5,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'BACK',
                                    style: GoogleFonts.lilitaOne(
                                      fontSize: 20,
                                      color: Colors.white,
                                      letterSpacing: 1.6,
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
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
