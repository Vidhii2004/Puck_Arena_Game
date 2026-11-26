import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puckarena/features/leaderboard/services/leaderboard_service.dart';
import 'package:puckarena/features/leaderboard/screens/leaderboard_ranked_screen.dart';

void main() {
  test('LeaderboardPlayer model tests', () {
    const player = LeaderboardPlayer(
      rank: 1,
      userId: 'test_user',
      name: 'TEST_SHOOTER',
      coins: 3000,
      avatar: 'assets/images/player1_avatar.png',
    );

    expect(player.rank, 1);
    expect(player.userId, 'test_user');
    expect(player.name, 'TEST_SHOOTER');
    expect(player.coins, 3000);
    expect(player.isCurrentUser, false);

    final map = player.toMap();
    expect(map['userId'], 'test_user');
    expect(map['name'], 'TEST_SHOOTER');
    expect(map['coins'], 3000);
    expect(map['avatar'], 'assets/images/player1_avatar.png');

    final updated = player.copyWith(coins: 3500, rank: 2, isCurrentUser: true);
    expect(updated.coins, 3500);
    expect(updated.rank, 2);
    expect(updated.isCurrentUser, true);
  });

  test('LeaderboardService calculateRank tests', () {
    final players = [
      const LeaderboardPlayer(rank: 1, userId: 'p1', name: 'P1', coins: 4000),
      const LeaderboardPlayer(rank: 2, userId: 'p2', name: 'P2', coins: 3000),
      const LeaderboardPlayer(rank: 3, userId: 'p3', name: 'P3', coins: 2000),
    ];

    // User is in the list
    expect(LeaderboardService.calculateRank(3000, players, userId: 'p2'), 2);

    // User is not in the list, coins higher than all
    expect(LeaderboardService.calculateRank(5000, players, userId: 'p_new'), 1);

    // User is between p2 and p3
    expect(LeaderboardService.calculateRank(2500, players, userId: 'p_new'), 3);

    // User is below all
    expect(LeaderboardService.calculateRank(1000, players, userId: 'p_new'), 4);
  });

  test('LeaderboardService default lists test', () {
    final ranked = LeaderboardService.getDefaultPlayers(LeaderboardTab.ranked);
    final league = LeaderboardService.getDefaultPlayers(LeaderboardTab.league);

    expect(ranked.isNotEmpty, true);
    expect(league.isNotEmpty, true);
    expect(ranked.first.rank, 1);
    expect(league.first.rank, 1);
  });
}
