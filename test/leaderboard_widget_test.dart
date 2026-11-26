import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puckarena/features/leaderboard/screens/leaderboard_ranked_screen.dart';
import 'package:puckarena/core/services/user_manager.dart';

void main() {
  testWidgets('LeaderboardRankedScreen renders parchment, tabs, and user bar', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LeaderboardRankedScreen(
          userCoins: 1500,
        ),
      ),
    );

    // Initial pump
    await tester.pump();

    // Verify Title banner & bottom nav bar label
    expect(find.text('LEADERBOARD'), findsNWidgets(2));

    // Verify Tab switcher and BottomNavBar labels
    expect(find.text('RANKED'), findsOneWidget);
    expect(find.text('LEAGUE'), findsNWidgets(2));

    // Verify BACK button
    expect(find.text('BACK'), findsOneWidget);

    // Verify User Username from UserManager
    expect(find.text(UserManager.username), findsWidgets);

    // Switch Tab to LEAGUE
    await tester.tap(find.text('LEAGUE').first, warnIfMissed: false);
    await tester.pump();

    // Still renders properly
    expect(find.text('LEAGUE'), findsNWidgets(2));
  });
}
