import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';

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

    final double frameWidth = (screenSize.width * 0.90).clamp(320.0, 360.0);
    final double frameHeight = (screenSize.height * 0.70).clamp(460.0, 500.0);

    final Widget content = Center(
      child: SizedBox(
        width: frameWidth,
        height: frameHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned.fill(
              top: 65,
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
              top: 130,
              bottom: 72,
              left: 50,
              right: 42,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSettingRow(
                      iconAsset: 'assets/images/Vector (19).png',
                      title: 'MUSIC',
                      value: _music,
                      onChanged: _toggleMusic,
                    ),
                    const SizedBox(height: 22),
                    _buildSettingRow(
                      iconAsset: 'assets/images/Group (5).png',
                      title: 'SOUND',
                      value: _sound,
                      onChanged: _toggleSound,
                    ),
                    const SizedBox(height: 22),
                    _buildSettingRow(
                      iconAsset: 'assets/images/Vector (18).png',
                      title: 'VIBRATION',
                      value: _vibration,
                      onChanged: _toggleVibration,
                    ),
                  ],
                ),
              ),
            ),

            Positioned(top: -10, child: _buildHeaderBanner(frameWidth)),

            // 4. Back button
            Positioned(bottom: 24, child: const GameBackButton()),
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
      width: 355,
      height: 182,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: 355,
            height: 182,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'SETTINGS',
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 45,
                color: const Color(0xFFF1C42B),
                letterSpacing: 1.5,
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
    required String iconAsset,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildIconBadge(iconAsset),

        const SizedBox(width: 14),

        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Stack(
              children: [
                // Black stroke outline matching Figma
                Text(
                  title,
                  maxLines: 1,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 18,
                    letterSpacing: 0.8,
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 3.6
                      ..color = const Color(0xFF1E0E05),
                  ),
                ),
                // Solid white fill matching Figma
                Text(
                  title,
                  maxLines: 1,
                  style: GoogleFonts.lilitaOne(
                    fontSize: 18,
                    letterSpacing: 0.8,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),

        _buildToggleSwitch(value: value, onChanged: onChanged),
      ],
    );
  }

  Widget _buildIconBadge(String assetPath) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/Group (4).png',
            width: 38,
            height: 38,
            fit: BoxFit.contain,
          ),
          Image.asset(assetPath, width: 20, height: 20, fit: BoxFit.contain),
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
        curve: Curves.easeInOut,
        width: 84,
        height: 28, // slightly taller for better touch target & visual balance
        padding: const EdgeInsets.all(
          2,
        ), // small padding so the thumb doesn't touch the edges
        decoration: BoxDecoration(
          color: const Color(0xFFD6C0A6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF9E7855), width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 3,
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
            height: 24,
            decoration: BoxDecoration(
              color: value ? const Color(0xFF22C55E) : const Color(0xFF4C270F),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: value
                    ? const Color(0xFF0F5A24)
                    : const Color(0xFF2E1506),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: value
                      ? const Color(0x4D22C55E)
                      : Colors.black.withValues(alpha: 0.35),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              value ? 'ON' : 'OFF',
              style: GoogleFonts.lilitaOne(
                fontSize: 15,
                color: Colors.white,
                letterSpacing: 0.8,
                height: 1.0,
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

  Widget _buildBackButton() => const GameBackButton();
}
