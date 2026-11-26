import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/core/models/nav_item_model.dart';

class BottomNavBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<NavItemModel>? customItems;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.customItems,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant BottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != _selectedIndex) {
      _selectedIndex = widget.currentIndex;
    }
  }

  List<NavItemModel> get items =>
      widget.customItems ??
      const [
        NavItemModel(
          image: 'assets/images/tournament.png',
          label: 'TOURNAMENTS',
        ),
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
            final isSelected = _selectedIndex == index;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedIndex = index;
                  });
                  widget.onTap(index);
                },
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
                          image: const DecorationImage(
                            image: AssetImage('assets/images/news.png'),
                            fit: BoxFit.fill,
                          ),
                          borderRadius: BorderRadius.circular(6),
                          border: isSelected
                              ? Border.all(
                                  color: const Color(0xFFFFC107),
                                  width: 1.6,
                                )
                              : null,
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
                            style: GoogleFonts.jersey25(
                              fontSize: 12,
                              color: isSelected
                                  ? const Color(0xFFFFD54F)
                                  : Colors.white,
                              letterSpacing: 0.5,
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
                        top: 3,
                        child: AnimatedScale(
                          scale: isSelected ? 1.08 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: SizedBox(
                            height: 45,
                            width: 50,
                            child: Image.asset(item.image, fit: BoxFit.cover),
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
