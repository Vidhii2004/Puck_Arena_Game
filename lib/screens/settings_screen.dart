import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class GameSettings {
  static final ValueNotifier<bool> musicEnabled = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> soundEnabled = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> vibrationEnabled = ValueNotifier<bool>(
    false,
  );
}

class SettingsScreen extends StatefulWidget {
  final bool isDialog;

  const SettingsScreen({super.key, this.isDialog = false});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        elevation: 0,
        child: SettingsScreen(isDialog: true),
      ),
    );
  }

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _music;
  late bool _sound;
  late bool _vibration;
  bool _isBackPressed = false;

  @override
  void initState() {
    super.initState();
    _music = GameSettings.musicEnabled.value;
    _sound = GameSettings.soundEnabled.value;
    _vibration = GameSettings.vibrationEnabled.value;
  }

  void _toggleMusic(bool value) {
    setState(() => _music = value);
    GameSettings.musicEnabled.value = value;
  }

  void _toggleSound(bool value) {
    setState(() => _sound = value);
    GameSettings.soundEnabled.value = value;
  }

  void _toggleVibration(bool value) {
    setState(() => _vibration = value);
    GameSettings.vibrationEnabled.value = value;
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;

    final double frameWidth = (screenSize.width * 0.92).clamp(320.0, 350.0);
    final double frameHeight = (screenSize.height * 0.72).clamp(460.0, 500.0);

    final Widget content = Center(
      child: SizedBox(
        width: frameWidth,
        height: frameHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned.fill(
              top: 70,
              bottom: 20,
              child: Image.asset(
                'assets/images/create.png',
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7E2B5),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFF7E3E0E),
                      width: 8,
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              top: 50,
              bottom: 72,
              left: 44,
              right: 40,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSettingRow(
                      icon: Icons.music_note_rounded,
                      title: 'MUSIC',
                      value: _music,
                      onChanged: _toggleMusic,
                    ),
                    const SizedBox(height: 18),
                    _buildSettingRow(
                      icon: Icons.volume_up_rounded,
                      title: 'SOUND',
                      value: _sound,
                      onChanged: _toggleSound,
                    ),
                    const SizedBox(height: 18),
                    _buildSettingRow(
                      icon: Icons.vibration_rounded,
                      title: 'VIBRATION',
                      value: _vibration,
                      onChanged: _toggleVibration,
                    ),
                  ],
                ),
              ),
            ),

            Positioned(top: 0, child: _buildHeaderBanner(frameWidth * 0.90)),

            // 4. Back button
            Positioned(bottom: 40, child: _buildBackButton()),
          ],
        ),
      ),
    );

    if (widget.isDialog) {
      return content;
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bgimage.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: const Color(0xFF1E1510)),
          ),
          // Subtle dim overlay
          Container(color: Colors.black.withOpacity(0.18)),
          SafeArea(child: content),
        ],
      ),
    );
  }

  Widget _buildHeaderBanner(double width) {
    return SizedBox(
      width: 347,
      height: 182,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: 347,
            height: 182,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              'SETTINGS',
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 30,
                color: const Color(0xFFF1C42B),
                letterSpacing: 1.2,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                  Shadow(
                    color: Color(0xFF5A2A00),
                    blurRadius: 1,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        _buildIconBadge(icon),
        const SizedBox(width: 14),

        Expanded(
          child: Text(
            title,
            style: GoogleFonts.lilitaOne(
              fontSize: 18,
              color: Colors.white,
              letterSpacing: 0.8,
              shadows: const [
                Shadow(
                  color: Color(0xFF3E1D0A),
                  blurRadius: 1,
                  offset: Offset(0, 1.5),
                ),
                Shadow(
                  color: Colors.black45,
                  blurRadius: 3,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
        ),

        _buildToggleSwitch(value: value, onChanged: onChanged),
      ],
    );
  }

  Widget _buildIconBadge(IconData icon) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE5696E), Color(0xFFC74349)],
        ),
        border: Border.all(color: const Color(0xFF882227), width: 2.0),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        color: Colors.white,
        size: 24,
        shadows: const [
          Shadow(color: Colors.black45, blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
    );
  }

  Widget _buildToggleSwitch({
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 92,
        height: 36,
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
          color: const Color(0xFFD6C0A6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFB89E80), width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 2,
              offset: Offset(0, 1.5),
            ),
          ],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 48,
            height: 30,
            decoration: BoxDecoration(
              color: value ? const Color(0xFF22C55E) : const Color(0xFF4A250E),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: value
                    ? const Color(0xFF0F5A24)
                    : const Color(0xFF5B361E),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: value ? const Color(0x4D22C55E) : Colors.black38,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              value ? 'ON' : 'OFF',
              style: GoogleFonts.lilitaOne(
                fontSize: 13,
                color: Colors.white,
                letterSpacing: 0.6,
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
    );
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isBackPressed = true),
      onTapCancel: () => setState(() => _isBackPressed = false),
      onTap: () {
        setState(() => _isBackPressed = false);
        HapticFeedback.lightImpact();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
      child: AnimatedScale(
        scale: _isBackPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: 154,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFFE53B52),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF1E0306), width: 2.2),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            'BACK',
            style: GoogleFonts.lilitaOne(
              fontSize: 18,
              color: Colors.white,
              letterSpacing: 1.1,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 2,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
