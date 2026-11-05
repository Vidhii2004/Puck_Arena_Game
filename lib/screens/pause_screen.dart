import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/screens/settings_screen.dart';

class PauseScreen extends StatefulWidget {
  const PauseScreen({super.key});

  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/bgimage.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF5BA3D9), Color(0xFF2E7D32)],
                  ),
                ),
              ),
            ),
          ),

          Center(
            child: SizedBox(
              width: 320,
              height: 480,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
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

                  Positioned(
                    top: -20,
                    left: 20,
                    right: 20,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(
                          'assets/images/privateroom.png',
                          height: 182,
                          width: 347,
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
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),



                        Padding(
                          padding: const EdgeInsets.only(top: 40),
                          child: Text(
                            'PAUSE',
                            style: GoogleFonts.lilitaOne(
                              fontSize: 45,
                              color: Color(0XFFF1C42B),
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Positioned(
                    top: 160,
                    left: 40,
                    right: 40,
                    child: Column(
                      children: [
                        _buildMenuButton(
                          'RESUME',
                          onTap: () {
                            // TODO: resume game
                            Navigator.pop(context);
                          },
                        ),
                        const SizedBox(height: 18),
                        _buildMenuButton(
                          'RESTART',
                          onTap: () {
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
                          },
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

  Widget _buildMenuButton(String text, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 227,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF808080).withOpacity(0.03),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: const Color(0xFF8B5A2B).withOpacity(0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: GoogleFonts.lilitaOne(
            fontSize: 24,
            color: Colors.white,
            letterSpacing: 1.5,
            shadows: const [
              Shadow(
                color: Colors.white54,
                blurRadius: 1,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
