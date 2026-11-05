import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:puckarena/screens/settings_screen.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/screens/room_created_screen.dart';
import 'package:puckarena/screens/join_room_screen.dart';
import 'package:puckarena/screens/coin_shop_screen.dart';
import 'package:puckarena/services/coin_manager.dart';
import 'package:puckarena/services/user_manager.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  Uint8List? get profileImage => UserManager.profileImage;
  final ImagePicker picker = ImagePicker();

  int selectedEntryFee = 100;
  int selectedRounds = 1;
  final TextEditingController roomNameController = TextEditingController();
  bool _isCreating = false;

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = math.Random();
    return List.generate(5, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<void> _handleCreateRoom() async {
    if (_isCreating) return;

    if (CoinManager.coins < selectedEntryFee) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough coins! Need $selectedEntryFee coins to create room.',
            style: GoogleFonts.lilitaOne(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final code = _generateRoomCode();
      final roomData = {
        'roomCode': code,
        'roomName': roomNameController.text.trim().isNotEmpty
            ? roomNameController.text.trim()
            : 'Puck Arena Room',
        'entryFee': selectedEntryFee,
        'rounds': selectedRounds,
        'hostId': UserManager.uid.isNotEmpty
            ? UserManager.uid
            : 'host_${DateTime.now().millisecondsSinceEpoch}',
        'hostName': UserManager.username,
        'guestId': null,
        'guestName': null,
        'status': 'waiting',
      };

      bool saved = false;
      try {
        await FirebaseDatabase.instance.ref('rooms/$code').set({
          ...roomData,
          'createdAt': ServerValue.timestamp,
        });
        saved = true;
      } catch (dbError) {
        debugPrint('Realtime DB set failed, using Firestore fallback: $dbError');
      }

      if (!saved) {
        await FirebaseFirestore.instance.collection('rooms').doc(code).set({
          ...roomData,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Room $code created! Code is ready on Join Screen.',
            style: GoogleFonts.lilitaOne(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF34C759),
          duration: const Duration(milliseconds: 1500),
        ),
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => JoinRoomScreen(
            initialCode: code,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error creating room: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to create room: $e',
              style: GoogleFonts.lilitaOne(color: Colors.white),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    UserManager.profileImageNotifier.addListener(_onProfileChanged);
  }

  void _onProfileChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    UserManager.profileImageNotifier.removeListener(_onProfileChanged);
    roomNameController.dispose();
    super.dispose();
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
        await UserManager.setProfileImage(bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: '),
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

  Widget buildProfileAvatar() {
    return GestureDetector(
      onTap: showImageOptions,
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
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.settings, color: Colors.white, size: 20);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCoinIcon({double size = 16}) {
    return Image.asset(
      'assets/images/coin.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.monetization_on,
          color: const Color(0xFFFFC107),
          size: size,
        );
      },
    );
  }

  Widget _buildOptionButton({
    required bool isSelected,
    required VoidCallback onTap,
    required bool showCoin,
    required String text,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: isSelected ? null : const Color(0xFFF3D6B8),
            gradient: isSelected
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF55D62A), Color(0xFF38B81B)],
                  )
                : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF237613)
                  : const Color(0xFFC79A73),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF1E6410).withOpacity(0.35)
                    : Colors.black.withOpacity(0.06),
                blurRadius: 3,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showCoin) ...[
                _buildCoinIcon(size: 16),
                const SizedBox(width: 4),
              ],
              Text(
                text,
                style: GoogleFonts.lilitaOne(
                  fontSize: showCoin ? 16 : 19,
                  color: isSelected ? Colors.white : const Color(0xFF683516),
                  letterSpacing: 0.5,
                  shadows: isSelected
                      ? const [
                          Shadow(
                            color: Color(0xFF1B5E0E),
                            blurRadius: 2,
                            offset: Offset(0, 1.5),
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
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
          // Background game board image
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
                          padding: const EdgeInsets.only(top: 35),
                          child: Text(
                            'CREATE ROOM',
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
                    height: 404,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        // Scroll image background
                        Image.asset(
                          'assets/images/create.png',
                          width: 378,
                          height: 404,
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

                        // Form content
                        Positioned(
                          top: 75,
                          left: 55,
                          right: 55,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  width: 204.18,
                                  height: 24,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF4C270F),
                                        Color(0xFF925B23),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(45),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'CREATING A ROOM COSTS',
                                        style: GoogleFonts.jersey20(
                                          color: Colors.white,
                                          fontSize: 14,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      _buildCoinIcon(size: 14),
                                      const SizedBox(width: 3),
                                      Text(
                                        '100',
                                        style: GoogleFonts.jersey20(
                                          color: Colors.white,
                                          fontSize: 14,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'ENTRY FEE ',
                                      style: GoogleFonts.jersey20(
                                        color: const Color(0xFF683516),
                                        fontSize: 16,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '(PER PLAYER)',
                                      style: GoogleFonts.jersey20(
                                        color: const Color(0xFF8E4A22),
                                        fontSize: 14,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 4),

                              Row(
                                children: [
                                  _buildOptionButton(
                                    isSelected: selectedEntryFee == 100,
                                    onTap: () =>
                                        setState(() => selectedEntryFee = 100),
                                    showCoin: true,
                                    text: '100',
                                  ),
                                  const SizedBox(width: 8),
                                  _buildOptionButton(
                                    isSelected: selectedEntryFee == 500,
                                    onTap: () =>
                                        setState(() => selectedEntryFee = 500),
                                    showCoin: true,
                                    text: '500',
                                  ),
                                  const SizedBox(width: 8),
                                  _buildOptionButton(
                                    isSelected: selectedEntryFee == 1000,
                                    onTap: () =>
                                        setState(() => selectedEntryFee = 1000),
                                    showCoin: true,
                                    text: '1000',
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              // Frame 682: NUMBER OF ROUNDS
                              Text(
                                'NUMBER OF ROUNDS',
                                style: GoogleFonts.jersey20(
                                  color: const Color(0xFF683516),
                                  fontSize: 16,
                                  letterSpacing: 1.4,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Row(
                                children: [
                                  _buildOptionButton(
                                    isSelected: selectedRounds == 1,
                                    onTap: () =>
                                        setState(() => selectedRounds = 1),
                                    showCoin: false,
                                    text: '1',
                                  ),
                                  const SizedBox(width: 8),
                                  _buildOptionButton(
                                    isSelected: selectedRounds == 3,
                                    onTap: () =>
                                        setState(() => selectedRounds = 3),
                                    showCoin: false,
                                    text: '3',
                                  ),
                                  const SizedBox(width: 8),
                                  _buildOptionButton(
                                    isSelected: selectedRounds == 5,
                                    onTap: () =>
                                        setState(() => selectedRounds = 5),
                                    showCoin: false,
                                    text: '5',
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'ROOM NAME ',
                                      style: GoogleFonts.jersey20(
                                        color: const Color(0xFF683516),
                                        fontSize: 16,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '(OPTIONAL)',
                                      style: GoogleFonts.jersey20(
                                        color: const Color(0xFF8E4A22),
                                        fontSize: 14,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 6),

                              Container(
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7EEE4),
                                  border: Border.all(
                                    color: const Color(0xFFDFC5A8),
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.centerLeft,
                                child: TextField(
                                  controller: roomNameController,
                                  style: GoogleFonts.lilitaOne(
                                    color: const Color(0xFF683516),
                                    fontSize: 13.5,
                                    letterSpacing: 0.8,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'ENTER ROOM NAME...',
                                    hintStyle: GoogleFonts.jersey20(
                                      color: const Color(0xFF8E8E8E),
                                      fontSize: 14,
                                      letterSpacing: 0.8,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Positioned(
                          bottom: 10,
                          child: GestureDetector(
                            onTap: _isCreating ? null : _handleCreateRoom,
                            child: Container(
                              width: 169,
                              height: 47,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF34C759),
                                    Color(0xFF34C759),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF0F5A21),
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.35),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: _isCreating
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      'CREATE ROOM',
                                      style: GoogleFonts.jersey20(
                                        fontSize: 18,
                                        color: Colors.white,
                                        letterSpacing: 1.2,
                                        shadows: const [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 2,
                                            offset: Offset(0, 1.5),
                                          ),
                                          Shadow(
                                            color: Color(0xFF0F5A21),
                                            blurRadius: 1,
                                            offset: Offset(0, 2),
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
