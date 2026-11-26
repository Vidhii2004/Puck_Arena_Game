import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:image_picker/image_picker.dart';
import 'package:puckarena/features/multiplayer/screens/room_created_screen.dart';
import 'package:puckarena/features/shop/screens/coin_shop_screen.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/lan_multiplayer_service.dart';
import 'package:puckarena/core/services/user_manager.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

class CreateRoomScreen extends StatefulWidget {
  final int initialRounds;

  const CreateRoomScreen({super.key, this.initialRounds = 1});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  Uint8List? get profileImage => UserManager.profileImage;
  final ImagePicker picker = ImagePicker();

  int selectedEntryFee = 100;
  late int selectedRounds;
  final TextEditingController roomNameController = TextEditingController();
  bool _isCreating = false;
  bool _showRoomNameError = false;

  @override
  void initState() {
    super.initState();
    selectedRounds = widget.initialRounds;
    UserManager.profileImageNotifier.addListener(_onProfileChanged);
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = math.Random();
    return List.generate(5, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<void> _handleCreateRoom() async {
    if (_isCreating) return;

    final roomName = roomNameController.text.trim();
    if (roomName.isEmpty) {
      setState(() => _showRoomNameError = true);
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter a room name!',
            style: GoogleFonts.jersey25(color: Colors.white, fontSize: 16),
          ),
          backgroundColor: const Color(0xFFC62828),
          duration: const Duration(milliseconds: 1500),
        ),
      );
      return;
    }

    if (CoinManager.coins < selectedEntryFee) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough coins! Need $selectedEntryFee coins to create room.',
            style: GoogleFonts.jersey25(color: Colors.white, fontSize: 16),
          ),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final code = _generateRoomCode();
      String devName = 'Host Device';
      try {
        devName = await LanMultiplayerService.instance.getDeviceName();
      } catch (_) {}

      final roomData = {
        'roomCode': code,
        'roomName': roomName,
        'entryFee': selectedEntryFee,
        'rounds': selectedRounds,
        'hostId': UserManager.uid.isNotEmpty
            ? UserManager.uid
            : 'host_${DateTime.now().millisecondsSinceEpoch}',
        'hostName': UserManager.username,
        'hostDeviceName': devName,
        'hostPlatform': kIsWeb ? 'web' : Platform.operatingSystem,
        'guestId': null,
        'guestName': null,
        'guestDeviceName': null,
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
        debugPrint(
          'Realtime DB set failed, using Firestore fallback: $dbError',
        );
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
            'Room $code created successfully!',
            style: GoogleFonts.jersey25(color: Colors.white, fontSize: 16),
          ),
          backgroundColor: const Color(0xFF34C759),
          duration: const Duration(milliseconds: 1500),
        ),
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RoomCreatedScreen(
            roomCode: code,
            roomName: roomName,
            entryFee: selectedEntryFee,
            rounds: selectedRounds,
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
              style: GoogleFonts.jersey25(color: Colors.white, fontSize: 16),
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
                style: GoogleFonts.jersey25(
                  color: Colors.white,
                  fontSize: 22,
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
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF2CB4E8), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0x4D2CB4E8), blurRadius: 8, spreadRadius: 1),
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
          height: 34,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(
                isSelected
                    ? 'assets/images/option_green_bg.png'
                    : 'assets/images/option_unselected_bg.png',
              ),
              fit: BoxFit.fill,
            ),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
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
                style: GoogleFonts.jersey25(
                  fontSize: showCoin ? 17 : 20,
                  color: isSelected ? Colors.white : const Color(0xFF5A2A0E),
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const GameCircleBackButton(),
                            const SizedBox(width: 8),
                            buildProfileAvatar(),
                          ],
                        ),
                        buildCoinBalance(),
                        buildSettingsButton(),
                      ],
                    ),
                  ),

                  SizedBox(
                    width: 274,
                    height: 141,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/goldencrown.png',
                          width: 274,
                          height: 141,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox.shrink();
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: Text(
                            'CREATE ROOM',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lilitaOne(
                              fontSize: 26,
                              color: Colors.white,
                              letterSpacing: 1.5,
                              shadows: const [
                                Shadow(
                                  color: Color(0xFF09204A),
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                                Shadow(
                                  color: Color(0xFF030E26),
                                  blurRadius: 1,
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
                        // Scroll image background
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

                        // Form content
                        Positioned(
                          top: 84,
                          left: 54,
                          right: 46,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  height: 26,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 3,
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
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 3,
                                        offset: const Offset(0, 1.5),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'CREATING A ROOM COSTS',
                                        style: GoogleFonts.jersey25(
                                          color: Colors.white,
                                          fontSize: 13,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      _buildCoinIcon(size: 15),
                                      const SizedBox(width: 3),
                                      Text(
                                        '100',
                                        style: GoogleFonts.jersey25(
                                          color: Colors.white,
                                          fontSize: 15,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              Text(
                                'ENTRY FEE (PER PLAYER)',
                                style: GoogleFonts.jersey25(
                                  color: const Color(0xFF5A2A0E),
                                  fontSize: 15,
                                  letterSpacing: 0.6,
                                ),
                              ),

                              const SizedBox(height: 6),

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

                              Text(
                                'NUMBER OF ROUNDS',
                                style: GoogleFonts.jersey25(
                                  color: const Color(0xFF5A2A0E),
                                  fontSize: 15,
                                  letterSpacing: 0.6,
                                ),
                              ),

                              const SizedBox(height: 6),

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

                              const SizedBox(height: 14),

                              Text(
                                'ROOM NAME',
                                style: GoogleFonts.jersey25(
                                  color: const Color(0xFF5A2A0E),
                                  fontSize: 15,
                                  letterSpacing: 0.6,
                                ),
                              ),

                              const SizedBox(height: 6),

                              Container(
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF9ED),
                                  border: Border.all(
                                    color: _showRoomNameError
                                        ? const Color(0xFFE53950)
                                        : const Color(0xFFDFC6A8),
                                    width: _showRoomNameError ? 2.0 : 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: TextField(
                                  controller: roomNameController,
                                  onChanged: (_) {
                                    if (_showRoomNameError) {
                                      setState(
                                        () => _showRoomNameError = false,
                                      );
                                    }
                                  },
                                  style: GoogleFonts.jersey25(
                                    color: const Color(0xFF4C270F),
                                    fontSize: 17,
                                    letterSpacing: 0.8,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'ENTER ROOM NAME...',
                                    hintStyle: GoogleFonts.jersey25(
                                      color: _showRoomNameError
                                          ? const Color(0xFFE57373)
                                          : const Color(0xFFA49488),
                                      fontSize: 16,
                                      letterSpacing: 0.8,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Positioned(
                          bottom: 22,
                          left: 54,
                          right: 46,
                          child: Center(
                            child: GestureDetector(
                              onTap: _isCreating ? null : _handleCreateRoom,
                              child: Container(
                                width: 160,
                                height: 52,
                                decoration: BoxDecoration(
                                  image: const DecorationImage(
                                    image: AssetImage('assets/images/green.png'),
                                    fit: BoxFit.fill,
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
                                        style: GoogleFonts.jersey25(
                                          fontSize: 22,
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
