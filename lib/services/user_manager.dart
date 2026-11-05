import 'dart:io' show File;
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class UserManager {
  UserManager._();

  static final uidNotifier = ValueNotifier<String>('');
  static final usernameNotifier = ValueNotifier<String>('CRAZY_SHOOTER');
  static final profileImageNotifier = ValueNotifier<Uint8List?>(null);
  static final isFirebaseConnected = ValueNotifier<bool>(false);
  static final trophiesNotifier = ValueNotifier<int>(450);

  static String get uid => uidNotifier.value;
  static String get username => usernameNotifier.value;
  static Uint8List? get profileImage => profileImageNotifier.value;
  static bool get isConnected => isFirebaseConnected.value;
  static int get trophies => trophiesNotifier.value;
  static set trophies(int val) => trophiesNotifier.value = val;

  static bool _initialized = false;
  static Future<void> init() async {
    if (_initialized) return;

    await _signInAnonymously();
    await _loadLocalProfile();

    _initialized = true;
  }

  static Future<void> setUsername(String name) async {
    usernameNotifier.value = name;
    await _saveProfile();
    await _syncProfileToFirebase(name);
  }

  static Future<void> _syncProfileToFirebase(String name) async {
    if (Firebase.apps.isEmpty || uid.isEmpty) return;
    try {
      await FirebaseDatabase.instance.ref('users/$uid').update({
        'username': name,
        'uid': uid,
        'trophies': trophies,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('Realtime DB user profile sync: $e');
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'username': name,
        'uid': uid,
        'trophies': trophies,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore user profile sync: $e');
    }
  }

  static Future<void> setProfileImage(Uint8List? bytes) async {
    profileImageNotifier.value = bytes;
    await _saveAvatar(bytes);
  }

  static Future<void> _signInAnonymously() async {
    try {
      if (Firebase.apps.isEmpty) {
        debugPrint('[FIREBASE] Firebase not initialized; skipping auth');
        return;
      }
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ?? (await auth.signInAnonymously()).user;

      if (user?.uid.isNotEmpty == true) {
        uidNotifier.value = user!.uid;
        isFirebaseConnected.value = true;
        debugPrint(' [FIREBASE CONNECTED] User UID: ${user.uid}');

        try {
          final snap = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
          if (snap.exists && snap.data()?['username'] != null) {
            final cloudName = snap.data()!['username'].toString().trim();
            if (cloudName.isNotEmpty) {
              usernameNotifier.value = cloudName;
            }
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Firebase anonymous sign-in error (handled): $e');
    }
  }

  static Future<void> _loadLocalProfile() async {
    try {
      if (kIsWeb) {
        if (uid.isEmpty) {
          final id = 'UID_${100000 + Random().nextInt(900000)}';
          uidNotifier.value = id;
        }
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final profileFile = File('${dir.path}/user_profile.txt');
      final avatarFile = File('${dir.path}/user_avatar.png');

      if (await profileFile.exists()) {
        final lines = await profileFile.readAsLines();

        if (uid.isEmpty && lines.isNotEmpty && lines[0].trim().isNotEmpty) {
          uidNotifier.value = lines[0].trim();
        }
        if (lines.length > 1 && lines[1].trim().isNotEmpty) {
          usernameNotifier.value = lines[1].trim();
        }
      }

      if (uid.isEmpty) {
        final id = 'UID_${100000 + Random().nextInt(900000)}';
        uidNotifier.value = id;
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
