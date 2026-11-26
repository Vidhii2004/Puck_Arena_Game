import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, Platform;
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/lan_multiplayer_service.dart';
import 'package:puckarena/features/leaderboard/services/leaderboard_service.dart';

class UserManager {
  UserManager._();

  static final uidNotifier = ValueNotifier<String>('');
  static final usernameNotifier = ValueNotifier<String>('CRAZY_SHOOTER');
  static final profileImageNotifier = ValueNotifier<Uint8List?>(null);
  static final isFirebaseConnected = ValueNotifier<bool>(false);
  static final isOnlineNotifier = ValueNotifier<bool>(false);
  static final onlineUsersCountNotifier = ValueNotifier<int>(1);
  static final trophiesNotifier = ValueNotifier<int>(450);

  static final totalMatchesNotifier = ValueNotifier<int>(0);
  static final gameWinsNotifier = ValueNotifier<int>(0);
  static final gameLosesNotifier = ValueNotifier<int>(0);
  static final winStreakNotifier = ValueNotifier<int>(0);
  static final highestWinStreakNotifier = ValueNotifier<int>(0);
  static final rankNotifier = ValueNotifier<String>('#1');

  static StreamSubscription<DatabaseEvent>? _presenceSubscription;
  static StreamSubscription<DatabaseEvent>? _onlineCountSubscription;
  static StreamSubscription<DatabaseEvent>? _statsSubscription;
  static StreamSubscription<List<LeaderboardPlayer>>? _leaderboardSub;
  static List<LeaderboardPlayer> _cachedPlayers = const [];
  static AppLifecycleListener? _lifecycleListener;

  static String get uid => uidNotifier.value;
  static String get username => usernameNotifier.value;
  static Uint8List? get profileImage => profileImageNotifier.value;
  static bool get isConnected => isFirebaseConnected.value;
  static bool get isOnline => isOnlineNotifier.value;
  static int get onlineCount => onlineUsersCountNotifier.value;
  static int get trophies => trophiesNotifier.value;
  static set trophies(int val) => trophiesNotifier.value = val;

  static int get totalMatches => totalMatchesNotifier.value;
  static int get gameWins => gameWinsNotifier.value;
  static int get gameLoses => gameLosesNotifier.value;
  static int get winStreak => winStreakNotifier.value;
  static int get highestWinStreak => highestWinStreakNotifier.value;
  static int get winRate =>
      totalMatches > 0 ? ((gameWins / totalMatches) * 100).round() : 0;
  static String get rank => rankNotifier.value;

  static bool _initialized = false;
  static String? _cachedDeviceId;

  static Future<String> getDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }
    final rawId = await LanMultiplayerService.instance.getPersistentDeviceId();
    _cachedDeviceId = rawId;
    return rawId;
  }

  static String generateDeterministicUserId(String deviceId) {
    int hash = 5381;
    for (int i = 0; i < deviceId.length; i++) {
      hash = ((hash << 5) + hash) + deviceId.codeUnitAt(i);
      hash = hash & 0x7FFFFFFF;
    }
    final numeric = 1000000 + (hash % 9000000);
    return '$numeric';
  }

  static Future<void> _initPersistentDeviceId() async {
    final devId = await getDeviceId();
    final deterministicId = generateDeterministicUserId(devId);
    if (uid.isEmpty) {
      uidNotifier.value = deterministicId;
    }
  }

  static Future<void> init() async {
    if (_initialized) return;

    await _initPersistentDeviceId();
    await _loadLocalProfile();
    await _loadLocalStats();
    await _signInAndSyncAccount();
    await _syncProfileToFirebase(username);
    _setupPresenceSystem();
    _listenToOnlineUsersCount();
    _setupRealtimeStatsSync();
    _setupRankCalculation();

    _initialized = true;
  }

  static Future<void> setUsername(String name) async {
    usernameNotifier.value = name;
    await _saveProfile();
    await _syncProfileToFirebase(name);
  }

  static void _setupPresenceSystem() {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;

    _presenceSubscription?.cancel();
    _lifecycleListener?.dispose();

    try {
      final userStatusDbRef = FirebaseDatabase.instance.ref('users/$uid');
      final connectedRef = FirebaseDatabase.instance.ref('.info/connected');

      _presenceSubscription = connectedRef.onValue.listen((event) async {
        final isConnected = event.snapshot.value == true;
        if (isConnected) {
          isFirebaseConnected.value = true;
          isOnlineNotifier.value = true;

          try {
            await userStatusDbRef.onDisconnect().update({
              'isOnline': false,
              'lastSeen': ServerValue.timestamp,
            });
          } catch (e) {
            debugPrint('Firebase onDisconnect setup error: $e');
          }

          try {
            await userStatusDbRef.update({
              'isOnline': true,
              'lastSeen': ServerValue.timestamp,
            });
          } catch (e) {
            debugPrint('Firebase set isOnline true error: $e');
          }

          try {
            await FirebaseFirestore.instance.collection('users').doc(uid).set({
              'isOnline': true,
              'lastSeen': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } catch (e) {
            debugPrint('Firestore set isOnline true error: $e');
          }
        } else {
          isOnlineNotifier.value = false;
        }
      });

      _lifecycleListener = AppLifecycleListener(
        onResume: () => setOnlineStatus(true),
        onPause: () => setOnlineStatus(false),
        onInactive: () => setOnlineStatus(false),
        onDetach: () => setOnlineStatus(false),
        onHide: () => setOnlineStatus(false),
        onShow: () => setOnlineStatus(true),
      );
    } catch (e) {
      debugPrint('Error setting up presence system: $e');
    }
  }

  static Future<void> setOnlineStatus(bool online) async {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;
    isOnlineNotifier.value = online;

    try {
      final userStatusDbRef = FirebaseDatabase.instance.ref('users/$uid');
      if (online) {
        await userStatusDbRef.onDisconnect().update({
          'isOnline': false,
          'lastSeen': ServerValue.timestamp,
        });
        await userStatusDbRef.update({
          'isOnline': true,
          'lastSeen': ServerValue.timestamp,
        });
      } else {
        await userStatusDbRef.update({
          'isOnline': false,
          'lastSeen': ServerValue.timestamp,
        });
      }
    } catch (e) {
      debugPrint('Error updating Realtime Database isOnline ($online): $e');
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'isOnline': online,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error updating Firestore isOnline ($online): $e');
    }
  }

  static void _listenToOnlineUsersCount() {
    if (Firebase.apps.isEmpty) return;
    try {
      _onlineCountSubscription?.cancel();
      _onlineCountSubscription = FirebaseDatabase.instance
          .ref('users')
          .orderByChild('isOnline')
          .equalTo(true)
          .onValue
          .listen((event) {
            if (event.snapshot.exists && event.snapshot.value is Map) {
              final count = (event.snapshot.value as Map).length;
              onlineUsersCountNotifier.value = count > 0 ? count : 1;
            } else {
              onlineUsersCountNotifier.value = isOnlineNotifier.value ? 1 : 0;
            }
          });
    } catch (e) {
      debugPrint('Error listening to online users count: $e');
    }
  }

  static Future<void> _syncProfileToFirebase(String name) async {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;
    String devName = 'Unknown Device';
    try {
      devName = await LanMultiplayerService.instance.getDeviceName();
    } catch (_) {}

    final platformName = kIsWeb ? 'web' : Platform.operatingSystem;
    final devId = await getDeviceId();

    final stats = {
      'totalMatches': totalMatches,
      'gameWins': gameWins,
      'gameLoses': gameLoses,
      'winStreak': winStreak,
      'highestWinStreak': highestWinStreak,
      'winRate': winRate,
    };

    try {
      await FirebaseDatabase.instance.ref('users/$uid').update({
        'username': name,
        'uid': uid,
        'deviceId': devId,
        'trophies': trophies,
        'deviceName': devName,
        'platform': platformName,
        'isOnline': isOnlineNotifier.value,
        'lastSeen': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
        ...stats,
      });
    } catch (e) {
      debugPrint('Realtime DB user profile sync: $e');
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'username': name,
        'uid': uid,
        'deviceId': devId,
        'trophies': trophies,
        'deviceName': devName,
        'platform': platformName,
        'isOnline': isOnlineNotifier.value,
        'lastSeen': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        ...stats,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore user profile sync: $e');
    }
  }

  static void _setupRealtimeStatsSync() {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;
    try {
      _statsSubscription?.cancel();
      _statsSubscription = FirebaseDatabase.instance
          .ref('users/$uid')
          .onValue
          .listen((event) {
            if (event.snapshot.exists && event.snapshot.value is Map) {
              final data = Map<String, dynamic>.from(
                event.snapshot.value as Map,
              );
              bool changed = false;
              if (data.containsKey('totalMatches')) {
                final val = (data['totalMatches'] as num?)?.toInt() ?? 0;
                if (val != totalMatchesNotifier.value) {
                  totalMatchesNotifier.value = val;
                  changed = true;
                }
              }
              if (data.containsKey('gameWins')) {
                final val = (data['gameWins'] as num?)?.toInt() ?? 0;
                if (val != gameWinsNotifier.value) {
                  gameWinsNotifier.value = val;
                  changed = true;
                }
              }
              if (data.containsKey('gameLoses')) {
                final val = (data['gameLoses'] as num?)?.toInt() ?? 0;
                if (val != gameLosesNotifier.value) {
                  gameLosesNotifier.value = val;
                  changed = true;
                }
              }
              if (data.containsKey('winStreak')) {
                final val = (data['winStreak'] as num?)?.toInt() ?? 0;
                if (val != winStreakNotifier.value) {
                  winStreakNotifier.value = val;
                  changed = true;
                }
              }
              if (data.containsKey('highestWinStreak')) {
                final val = (data['highestWinStreak'] as num?)?.toInt() ?? 0;
                if (val != highestWinStreakNotifier.value) {
                  highestWinStreakNotifier.value = val;
                  changed = true;
                }
              }
              if (changed) {
                _saveStatsLocally();
              }
            }
          });
    } catch (e) {
      debugPrint('Realtime stats sync error: $e');
    }
  }

  static void _setupRankCalculation() {
    try {
      _leaderboardSub?.cancel();
      _leaderboardSub =
          LeaderboardService.getLeaderboardStream(LeaderboardTab.ranked)
              .listen((players) {
                _cachedPlayers = players;
                _updateCalculatedRank();
              });

      CoinManager.coinsNotifier.removeListener(_updateCalculatedRank);
      CoinManager.coinsNotifier.addListener(_updateCalculatedRank);
    } catch (e) {
      debugPrint('Error setting up rank calculation: $e');
    }
  }

  static void _updateCalculatedRank() {
    if (_cachedPlayers.isEmpty) {
      rankNotifier.value = '#1';
      return;
    }
    final calc = LeaderboardService.calculateRank(
      CoinManager.coins,
      _cachedPlayers,
      userId: uid,
    );
    rankNotifier.value = '#$calc';
  }

  static Future<void> recordMatchResult({required bool isWin}) async {
    final newTotalMatches = totalMatches + 1;
    final newWins = isWin ? gameWins + 1 : gameWins;
    final newLoses = isWin ? gameLoses : gameLoses + 1;
    final newStreak = isWin ? winStreak + 1 : 0;
    final newHighestStreak = newStreak > highestWinStreak
        ? newStreak
        : highestWinStreak;

    totalMatchesNotifier.value = newTotalMatches;
    gameWinsNotifier.value = newWins;
    gameLosesNotifier.value = newLoses;
    winStreakNotifier.value = newStreak;
    highestWinStreakNotifier.value = newHighestStreak;

    await _saveStatsLocally();
    await _syncStatsToFirebase();
  }

  static Future<void> _syncStatsToFirebase() async {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;

    final stats = {
      'totalMatches': totalMatches,
      'gameWins': gameWins,
      'gameLoses': gameLoses,
      'winStreak': winStreak,
      'highestWinStreak': highestWinStreak,
      'winRate': winRate,
    };

    try {
      await FirebaseDatabase.instance.ref('users/$uid').update({
        ...stats,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('Realtime DB sync stats error: $e');
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        ...stats,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore sync stats error: $e');
    }
  }

  static Future<void> _loadLocalStats() async {
    try {
      if (kIsWeb) return;
      final dir = await getApplicationDocumentsDirectory();
      final statsFile = File('${dir.path}/user_stats.json');
      if (await statsFile.exists()) {
        final content = await statsFile.readAsString();
        final data = jsonDecode(content);
        if (data is Map<String, dynamic>) {
          if (data.containsKey('totalMatches')) {
            totalMatchesNotifier.value =
                (data['totalMatches'] as num?)?.toInt() ?? 0;
          }
          if (data.containsKey('gameWins')) {
            gameWinsNotifier.value = (data['gameWins'] as num?)?.toInt() ?? 0;
          }
          if (data.containsKey('gameLoses')) {
            gameLosesNotifier.value = (data['gameLoses'] as num?)?.toInt() ?? 0;
          }
          if (data.containsKey('winStreak')) {
            winStreakNotifier.value = (data['winStreak'] as num?)?.toInt() ?? 0;
          }
          if (data.containsKey('highestWinStreak')) {
            highestWinStreakNotifier.value =
                (data['highestWinStreak'] as num?)?.toInt() ?? 0;
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading local stats: $e');
    }
  }

  static Future<void> _saveStatsLocally() async {
    try {
      if (kIsWeb) return;
      final dir = await getApplicationDocumentsDirectory();
      final statsFile = File('${dir.path}/user_stats.json');
      final data = {
        'totalMatches': totalMatches,
        'gameWins': gameWins,
        'gameLoses': gameLoses,
        'winStreak': winStreak,
        'highestWinStreak': highestWinStreak,
        'winRate': winRate,
      };
      await statsFile.writeAsString(jsonEncode(data));
    } catch (e) {
      debugPrint('Error saving local stats: $e');
    }
  }

  static Future<void> setProfileImage(Uint8List? bytes) async {
    profileImageNotifier.value = bytes;
    await _saveAvatar(bytes);
  }

  static Future<void> _signInAndSyncAccount() async {
    final devId = await getDeviceId();
    final deterministicId = generateDeterministicUserId(devId);

    if (uid.isEmpty) {
      uidNotifier.value = deterministicId;
    }

    if (Firebase.apps.isEmpty) return;

    try {
      final auth = FirebaseAuth.instance;
      User? user = auth.currentUser;
      if (user == null) {
        user = await auth.authStateChanges().first.timeout(
          const Duration(milliseconds: 1500),
          onTimeout: () => null,
        );
      }
      if (user != null && !user.isAnonymous) {
        uidNotifier.value = user.uid;
        if (user.displayName != null && user.displayName!.isNotEmpty) {
          usernameNotifier.value = user.displayName!;
        }
      }
      isFirebaseConnected.value = true;
    } catch (e) {
      debugPrint('Firebase Auth state check: $e');
    }

    String targetUid = uid;

    try {
      final deviceDoc = await FirebaseFirestore.instance
          .collection('devices')
          .doc(devId)
          .get();

      if (deviceDoc.exists && deviceDoc.data() != null) {
        final savedUid = deviceDoc.data()!['uid']?.toString().trim();
        if (savedUid != null && savedUid.isNotEmpty) {
          targetUid = savedUid;
          uidNotifier.value = targetUid;
          debugPrint(
            ' [DEVICE LINK] Reinstall recognized! Restoring persistent UID: $targetUid',
          );
        }
      } else {
        await FirebaseFirestore.instance.collection('devices').doc(devId).set({
          'uid': targetUid,
          'deviceId': devId,
          'createdAt': FieldValue.serverTimestamp(),
          'lastSeen': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Firestore device mapping check: $e');
    }

    try {
      final rtdbDeviceSnap = await FirebaseDatabase.instance
          .ref('devices/$devId')
          .get();
      if (rtdbDeviceSnap.exists && rtdbDeviceSnap.value is Map) {
        final rtdbMap = Map<String, dynamic>.from(rtdbDeviceSnap.value as Map);
        final rtdbUid = rtdbMap['uid']?.toString().trim();
        if (rtdbUid != null && rtdbUid.isNotEmpty) {
          targetUid = rtdbUid;
          uidNotifier.value = targetUid;
        }
      } else {
        await FirebaseDatabase.instance.ref('devices/$devId').update({
          'uid': targetUid,
          'deviceId': devId,
          'updatedAt': ServerValue.timestamp,
        });
      }
    } catch (e) {
      debugPrint('Realtime DB device mapping check: $e');
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .get();

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        if (data['username'] != null) {
          final cloudName = data['username'].toString().trim();
          if (cloudName.isNotEmpty) {
            usernameNotifier.value = cloudName;
          }
        }
        if (data['trophies'] != null) {
          trophiesNotifier.value = (data['trophies'] as num).toInt();
        }
        if (data['totalMatches'] != null) {
          totalMatchesNotifier.value = (data['totalMatches'] as num).toInt();
        }
        if (data['gameWins'] != null) {
          gameWinsNotifier.value = (data['gameWins'] as num).toInt();
        }
        if (data['gameLoses'] != null) {
          gameLosesNotifier.value = (data['gameLoses'] as num).toInt();
        }
        if (data['winStreak'] != null) {
          winStreakNotifier.value = (data['winStreak'] as num).toInt();
        }
        if (data['highestWinStreak'] != null) {
          highestWinStreakNotifier.value = (data['highestWinStreak'] as num)
              .toInt();
        }
        _saveStatsLocally();
      }
    } catch (e) {
      debugPrint('Cloud profile restore error: $e');
    }

    await _saveProfile();
  }

  static Future<void> _loadLocalProfile() async {
    try {
      final devId = await getDeviceId();
      final deterministicId = generateDeterministicUserId(devId);

      if (kIsWeb) {
        if (uid.isEmpty) {
          uidNotifier.value = deterministicId;
        }
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final profileFile = File('${dir.path}/user_profile.txt');
      final avatarFile = File('${dir.path}/user_avatar.png');

      if (await profileFile.exists()) {
        final lines = await profileFile.readAsLines();

        if (lines.isNotEmpty && lines[0].trim().isNotEmpty) {
          uidNotifier.value = lines[0].trim();
        }
        if (lines.length > 1 && lines[1].trim().isNotEmpty) {
          usernameNotifier.value = lines[1].trim();
        }
      }

      if (uid.isEmpty) {
        uidNotifier.value = deterministicId;
        await _saveProfile();
      }

      if (await avatarFile.exists()) {
        profileImageNotifier.value = await avatarFile.readAsBytes();
      }
    } catch (_) {}
  }

  static Future<void> _saveProfile() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/user_profile.txt');
      await file.writeAsString('$uid\n$username');
    } catch (_) {}
  }

  static Future<void> _saveAvatar(Uint8List? bytes) async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/user_avatar.png');

      if (bytes != null) {
        await file.writeAsBytes(bytes);
      } else if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
