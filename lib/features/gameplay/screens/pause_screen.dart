import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/features/home/screens/home_screen.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';

class PauseScreen extends StatefulWidget {
  final VoidCallback? onResume;
  final VoidCallback? onRestart;
  final VoidCallback? onExit;
  final bool isDialog;

  const PauseScreen({
    super.key,
    this.onResume,
    this.onRestart,
    this.onExit,
    this.isDialog = false,
  });

  /// Displays the PauseScreen as a modal dialog over the active gameplay screen.
  static Future<void> show(
    BuildContext context, {
    VoidCallback? onResume,
    VoidCallback? onRestart,
    VoidCallback? onExit,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        elevation: 0,
        child: PauseScreen(
          isDialog: true,
          onResume: onResume,
          onRestart: onRestart,
          onExit: onExit,
        ),
      ),
    );
  }

  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> {
  @override
  Widget build(BuildContext context) {
    final cardContent = PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          widget.onResume?.call();
        }
      },
      child: Center(
        child: SizedBox(
          width: 320,
          height: 480,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Wooden background card
              Positioned(
                top: 70,
                left: 0,
                right: 0,
                bottom: 0,
                child: Image.asset(
                  'assets/images/create.png',
                  fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D5B5),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFF8B5A2B),
                        width: 8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Crown Banner Header with 'PAUSE'
              Positioned(
                top:10,
                child: SizedBox(
                  width: 374,
                  height: 182,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/images/goldencrown.png',
                        height: 182,
                        width: 374,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/images/privateroom.png',
                          height: 182,
                          width: 374,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Container(
                            height: 90,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1A5FB4), Color(0xFF3584E4)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFFD700),
                                width: 4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          'PAUSE',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lilitaOne(
                            fontSize: 38,
                            color: const Color(0xFFF1C42B),
                            letterSpacing: 2,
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
                ),
              ),

              // Menu Buttons
              Positioned(
                top: 162,
                left: 40,
                right: 40,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildMenuButton(
                      'RESUME',
                      onTap: () {
                        Navigator.pop(context);
                        widget.onResume?.call();
                      },
                    ),
                    const SizedBox(height: 18),
                    _buildMenuButton(
                      'RESTART',
                      onTap: () {
                        Navigator.pop(context);
                        widget.onRestart?.call();
                      },
                    ),
                    const SizedBox(height: 18),
                    _buildMenuButton(
                      'SETTINGS',
                      onTap: () {
                        SettingsScreen.show(context);
                      },
                    ),
                    const SizedBox(height: 18),
                    _buildMenuButton(
                      'EXIT',
                      onTap: () {
                        Navigator.pop(context);
                        if (widget.onExit != null) {
                          widget.onExit!();
                        } else {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context)
                                .popUntil((route) => route.isFirst);
                          } else {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HomeScreen(),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.isDialog) {
      return cardContent;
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
          Container(color: Colors.black.withOpacity(0.4)),
          SafeArea(child: cardContent),
        ],
      ),
    );
  }

  Widget _buildMenuButton(String text, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 227,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFC9B08B).withOpacity(0.40),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: const Color(0xFF8B5A2B).withOpacity(0.45),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: GoogleFonts.lilitaOne(
            fontSize: 22,
            color: Colors.white,
            letterSpacing: 1.5,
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
    );
  }
}
