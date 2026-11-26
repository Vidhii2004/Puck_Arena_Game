import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';

enum LeaderboardTab { ranked, league }

class LeaderboardPlayer {
  final int rank;
  final String userId;
  final String name;
  final int coins;
  final String? avatar;
  final String? avatarBase64;
  final bool isCurrentUser;

  const LeaderboardPlayer({
    required this.rank,
    this.userId = '',
    required this.name,
    required this.coins,
    this.avatar,
    this.avatarBase64,
    this.isCurrentUser = false,
  });

  LeaderboardPlayer copyWith({
    int? rank,
    String? userId,
    String? name,
    int? coins,
    String? avatar,
    String? avatarBase64,
    bool? isCurrentUser,
  }) {
    return LeaderboardPlayer(
      rank: rank ?? this.rank,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      coins: coins ?? this.coins,
      avatar: avatar ?? this.avatar,
      avatarBase64: avatarBase64 ?? this.avatarBase64,
      isCurrentUser: isCurrentUser ?? this.isCurrentUser,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'coins': coins,
      if (avatar != null) 'avatar': avatar,
      if (avatarBase64 != null) 'avatarBase64': avatarBase64,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory LeaderboardPlayer.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    int rank = 0,
    String? currentUserId,
  }) {
    final data = doc.data() ?? {};
    final uid = (data['userId'] as String?) ?? doc.id;
    final isCurrent =
        currentUserId != null &&
        currentUserId.isNotEmpty &&
        uid == currentUserId;

    return LeaderboardPlayer(
      rank: rank,
      userId: uid,
      name: (data['name'] as String?)?.isNotEmpty == true
          ? (data['name'] as String)
          : 'PLAYER',
      coins: (data['coins'] as num?)?.toInt() ?? 0,
      avatar: data['avatar'] as String?,
      avatarBase64: data['avatarBase64'] as String?,
      isCurrentUser: isCurrent,
    );
  }
}

class LeaderboardService {
  LeaderboardService._();

  static FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  static const String rankedCollection = 'leaderboard_ranked';
  static const String leagueCollection = 'leaderboard_league';

  static String collectionNameFor(LeaderboardTab tab) {
    return tab == LeaderboardTab.ranked ? rankedCollection : leagueCollection;
  }

  static final List<LeaderboardPlayer> defaultRankedPlayers = [
    const LeaderboardPlayer(
      rank: 1,
      userId: 'bot_viper',
      name: 'VIPER',
      coins: 3400,
      avatar: 'assets/images/player1_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 2,
      userId: 'bot_shadow',
      name: 'SHADOW',
      coins: 3150,
      avatar: 'assets/images/hud_avatar_left.png',
    ),
    const LeaderboardPlayer(
      rank: 3,
      userId: 'bot_blaze',
      name: 'BLAZE',
      coins: 2850,
      avatar: 'assets/images/hud_avatar_right.png',
    ),
    const LeaderboardPlayer(
      rank: 4,
      userId: 'bot_titan',
      name: 'TITAN',
      coins: 2600,
      avatar: 'assets/images/player2_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 5,
      userId: 'bot_frost',
      name: 'FROST',
      coins: 2350,
      avatar: 'assets/images/person.png',
    ),
    const LeaderboardPlayer(
      rank: 6,
      userId: 'bot_viktor',
      name: 'VIKTOR',
      coins: 2100,
      avatar: 'assets/images/player1_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 7,
      userId: 'bot_alex',
      name: 'ALEX',
      coins: 1850,
      avatar: 'assets/images/hud_avatar_left.png',
    ),
    const LeaderboardPlayer(
      rank: 8,
      userId: 'bot_elena',
      name: 'ELENA',
      coins: 1650,
      avatar: 'assets/images/person.png',
    ),
    const LeaderboardPlayer(
      rank: 9,
      userId: 'bot_striker',
      name: 'STRIKER',
      coins: 1450,
      avatar: 'assets/images/player2_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 10,
      userId: 'bot_phoenix',
      name: 'PHOENIX',
      coins: 1250,
      avatar: 'assets/images/hud_avatar_right.png',
    ),
    const LeaderboardPlayer(
      rank: 11,
      userId: 'bot_nova',
      name: 'NOVA',
      coins: 1100,
      avatar: 'assets/images/person.png',
    ),
    const LeaderboardPlayer(
      rank: 12,
      userId: 'bot_daiko',
      name: 'DAIKO',
      coins: 950,
      avatar: 'assets/images/player1_avatar.png',
    ),
  ];

  static final List<LeaderboardPlayer> defaultLeaguePlayers = [
    const LeaderboardPlayer(
      rank: 1,
      userId: 'bot_daiko',
      name: 'DAIKO',
      coins: 5200,
      avatar: 'assets/images/player1_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 2,
      userId: 'bot_titan',
      name: 'TITAN',
      coins: 4850,
      avatar: 'assets/images/player2_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 3,
      userId: 'bot_viper',
      name: 'VIPER',
      coins: 4400,
      avatar: 'assets/images/hud_avatar_left.png',
    ),
    const LeaderboardPlayer(
      rank: 4,
      userId: 'bot_shadow',
      name: 'SHADOW',
      coins: 3950,
      avatar: 'assets/images/hud_avatar_right.png',
    ),
    const LeaderboardPlayer(
      rank: 5,
      userId: 'bot_blaze',
      name: 'BLAZE',
      coins: 3600,
      avatar: 'assets/images/person.png',
    ),
    const LeaderboardPlayer(
      rank: 6,
      userId: 'bot_frost',
      name: 'FROST',
      coins: 3150,
      avatar: 'assets/images/player1_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 7,
      userId: 'bot_nova',
      name: 'NOVA',
      coins: 2700,
      avatar: 'assets/images/hud_avatar_left.png',
    ),
    const LeaderboardPlayer(
      rank: 8,
      userId: 'bot_phoenix',
      name: 'PHOENIX',
      coins: 2300,
      avatar: 'assets/images/hud_avatar_right.png',
    ),
    const LeaderboardPlayer(
      rank: 9,
      userId: 'bot_striker',
      name: 'STRIKER',
      coins: 1950,
      avatar: 'assets/images/player2_avatar.png',
    ),
    const LeaderboardPlayer(
      rank: 10,
      userId: 'bot_viktor',
      name: 'VIKTOR',
      coins: 1600,
      avatar: 'assets/images/person.png',
    ),
    const LeaderboardPlayer(
      rank: 11,
      userId: 'bot_alex',
      name: 'ALEX',
      coins: 1350,
      avatar: 'assets/images/hud_avatar_left.png',
    ),
    const LeaderboardPlayer(
      rank: 12,
      userId: 'bot_elena',
      name: 'ELENA',
      coins: 1100,
      avatar: 'assets/images/person.png',
    ),
  ];

  static List<LeaderboardPlayer> getDefaultPlayers(LeaderboardTab tab) {
    return tab == LeaderboardTab.ranked
        ? List.of(defaultRankedPlayers)
        : List.of(defaultLeaguePlayers);
  }

  static Stream<List<LeaderboardPlayer>> getLeaderboardStream(
    LeaderboardTab tab,
  ) {
    if (Firebase.apps.isEmpty) {
      return Stream.value(getDefaultPlayers(tab));
    }

    final collection = collectionNameFor(tab);
    try {
      return _firestore
          .collection(collection)
          .orderBy('coins', descending: true)
          .limit(50)
          .snapshots()
          .map<List<LeaderboardPlayer>>((snapshot) {
            final currentUid = UserManager.uid;
            final players = <LeaderboardPlayer>[];
            for (int i = 0; i < snapshot.docs.length; i++) {
              final doc = snapshot.docs[i];
              players.add(
                LeaderboardPlayer.fromFirestore(
                  doc,
                  rank: i + 1,
                  currentUserId: currentUid,
                ),
              );
            }
            return players;
          })
          .handleError((error, stackTrace) {
            debugPrint(
              ' [FIRESTORE] Leaderboard stream error (fallback): $error',
            );
            return getDefaultPlayers(tab);
          });
    } catch (e) {
      debugPrint(' [FIRESTORE] Stream creation failed: $e');
      return Stream.value(getDefaultPlayers(tab));
    }
  }

  static Future<void> syncUserScore({
    required LeaderboardTab tab,
    int? coins,
  }) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final uid = UserManager.uid;
      if (uid.isEmpty) return;

      final currentCoins = coins ?? CoinManager.coins;
      final name = UserManager.username.isNotEmpty
          ? UserManager.username
          : 'YOU';
      final Uint8List? avatarBytes = UserManager.profileImage;
      final String? base64Avatar = avatarBytes != null
          ? base64Encode(avatarBytes)
          : null;

      final collection = collectionNameFor(tab);
      final docRef = _firestore.collection(collection).doc(uid);

      await docRef.set({
        'userId': uid,
        'name': name,
        'coins': currentCoins,
        if (base64Avatar != null) 'avatarBase64': base64Avatar,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint(
        ' [FIRESTORE] Synced user score: $name ($currentCoins coins) to $collection',
      );
    } catch (e) {
      debugPrint(
        ' [FIRESTORE] Sync user score failed (offline or permission): $e',
      );
    }
  }

  static bool _seedingRanked = false;
  static bool _seedingLeague = false;

  static Future<void> seedIfEmpty(LeaderboardTab tab) async {
    if (Firebase.apps.isEmpty) return;
    if (tab == LeaderboardTab.ranked && _seedingRanked) return;
    if (tab == LeaderboardTab.league && _seedingLeague) return;

    if (tab == LeaderboardTab.ranked) _seedingRanked = true;
    if (tab == LeaderboardTab.league) _seedingLeague = true;

    try {
      final collection = collectionNameFor(tab);
      final snapshot = await _firestore.collection(collection).limit(1).get();

      if (snapshot.docs.isEmpty) {
        debugPrint(' [FIRESTORE] Seeding initial $collection players...');
        final defaults = tab == LeaderboardTab.ranked
            ? defaultRankedPlayers
            : defaultLeaguePlayers;

        final batch = _firestore.batch();
        for (final player in defaults) {
          final docRef = _firestore.collection(collection).doc(player.userId);
          batch.set(docRef, player.toMap());
        }
        await batch.commit();
        debugPrint(' [FIRESTORE] Initial seed completed for $collection');
      }
    } catch (e) {
      debugPrint(' [FIRESTORE] Seed failed: $e');
    }
  }

  static int calculateRank(
    int userCoins,
    List<LeaderboardPlayer> players, {
    String? userId,
  }) {
    if (userId != null && userId.isNotEmpty) {
      for (final p in players) {
        if (p.userId == userId || p.isCurrentUser) {
          return p.rank;
        }
      }
    }

    int rank = 1;
    for (final p in players) {
      if (userCoins < p.coins) {
        rank++;
      }
    }
    return rank;
  }
}
