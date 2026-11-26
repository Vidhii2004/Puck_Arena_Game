import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puckarena/features/shop/screens/daily_spin_screen.dart';
import 'package:puckarena/features/gameplay/screens/gameplay_tutorial_screen.dart';
import 'package:puckarena/features/gameplay/screens/one_vs_one_game_screen.dart';
import 'package:puckarena/features/ranked/screens/rank_match_finder_screen.dart';
import 'package:puckarena/features/ranked/screens/ranked_game_ready_screen.dart';
import 'package:puckarena/features/ranked/screens/ranked_match_game_screen.dart';

void main() {
  testWidgets('GameplayTutorialScreen renders tutorial and start button', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameplayTutorialScreen(entryFee: 100),
      ),
    );

    expect(find.byType(GameplayTutorialScreen), findsOneWidget);
    expect(find.text('ROUND 4'), findsOneWidget);
    expect(find.text('RANK #12121'), findsOneWidget);
    expect(find.text('RANK #1212'), findsOneWidget);
  });
  testWidgets('RankedMatchGameScreen builds and renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RankedMatchGameScreen(),
      ),
    );

    expect(find.byType(RankedMatchGameScreen), findsOneWidget);
    expect(find.text('1500'), findsOneWidget);
  });

  testWidgets('RankMatchFinderScreen renders searching state with globe', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RankMatchFinderScreen(entryFee: 100),
      ),
    );

    expect(find.text('FINDING YOUR OPPONENT...'), findsOneWidget);
    expect(find.text('JOHN_SNOW'), findsOneWidget);
  });

  testWidgets('RankedGameReadyScreen renders matchup and players', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RankedGameReadyScreen(entryFee: 100),
      ),
    );

    expect(find.byType(RankedGameReadyScreen), findsOneWidget);
    expect(find.text('RANKED GAME'), findsOneWidget);
    expect(find.text('ROUND 4'), findsOneWidget);
    expect(find.text('READY?'), findsOneWidget);
    expect(find.text('JOHN_SNOW'), findsOneWidget);
    expect(find.text('QUESTANURIA'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('OneVsOneGameScreen renders game board', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: OneVsOneGameScreen(entryFee: 100),
      ),
    );

    expect(find.byType(OneVsOneGameScreen), findsOneWidget);
    expect(find.text('ROUND 4'), findsOneWidget);
    expect(find.text('RANK #12121'), findsOneWidget);
    expect(find.text('RANK #1212'), findsOneWidget);
  });

  testWidgets('DailySpinScreen renders wheel and SPIN & WIN button', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DailySpinScreen(initialCoins: 1500, initialNotes: 12),
      ),
    );

    expect(find.byType(DailySpinScreen), findsOneWidget);
    expect(find.text('SPIN & WIN'), findsOneWidget);
    expect(find.text('1500'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('1 FREE SPIN AVAILABLE'), findsOneWidget);
  });
}
