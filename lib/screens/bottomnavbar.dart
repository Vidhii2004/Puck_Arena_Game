import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/model/nav_item_model.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<NavItemModel>? customItems;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.customItems,
  });

  List<NavItemModel> get items =>
      customItems ??
      const [
        NavItemModel(image: 'assets/images/tournament.png', label: 'LEAGUE'),
        NavItemModel(
          image: 'assets/images/dailyquest.png',
          label: 'DAILY QUEST',
        ),
        NavItemModel(image: 'assets/images/inventory.png', label: 'INVENTORY'),
        NavItemModel(
          image: 'assets/images/leaderboard.png',
          label: 'LEADERBOARD',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 74,
        margin: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(items.length, (index) {
            final item = items[index];
            final isSelected = currentIndex == index;

            return Expanded(
              child: GestureDetector(
                onTap: () => onTap(index),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 74,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        height: 50,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isSelected
                                ? const [
                                    Color(0xFF3F4860),
                                    Color(0xFF2E3446),
                                    Color(0xFF222736),
                                  ]
                                : const [
                                    Color(0xFF363C50),
                                    Color(0xFF282D3D),
                                    Color(0xFF1D212E),
                                  ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFFFC107)
                                : const Color(0xFF141622),
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.55),
                              blurRadius: 5,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        alignment: Alignment.bottomCenter,
                        padding: const EdgeInsets.only(
                          bottom: 5,
                          left: 2,
                          right: 2,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lilitaOne(
                              fontSize: 10.5,
                              color: isSelected
                                  ? const Color(0xFFFFD54F)
                                  : Colors.white,
                              letterSpacing: 0.2,
                              shadows: const [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 3,
                                  offset: Offset(0, 1.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      Positioned(
                        top: 0,
                        child: AnimatedScale(
                          scale: isSelected ? 1.08 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: SizedBox(
                            height: 45,
                            width: 50,
                            child: Image.asset(item.image, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
