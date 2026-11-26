import 'dart:io' show File;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:puckarena/core/services/user_manager.dart';

class CoinManager {
  CoinManager._();

  static final ValueNotifier<int> coinsNotifier = ValueNotifier<int>(1500);

  static int get coins => coinsNotifier.value;

  static set coins(int value) {
    if (coinsNotifier.value != value) {
      coinsNotifier.value = value;
      _saveLocalCoins();
      _syncToFirestore();
    }
  }

  static Future<void> addCoins(int amount) async {
    if (amount > 0) {
      coinsNotifier.value += amount;
      await _saveLocalCoins();
      await _syncToFirestore();
    }
  }

  static Future<bool> spendCoins(int amount) async {
    if (amount <= 0) return true;
    if (coinsNotifier.value >= amount) {
      coinsNotifier.value -= amount;
      await _saveLocalCoins();
      await _syncToFirestore();
      return true;
    }
    return false;
  }

  static Future<void> reset([int initial = 1500]) async {
    coinsNotifier.value = initial;
    await _saveLocalCoins();
    await _syncToFirestore();
  }

  static Future<void> _saveLocalCoins() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/user_coins.txt');
      await file.writeAsString(coinsNotifier.value.toString());
      debugPrint(
        ' [CoinManager] Saved ${coinsNotifier.value} coins to local storage',
      );
    } catch (e) {
      debugPrint(' [CoinManager] _saveLocalCoins error: $e');
    }
  }

  static Future<void> _loadLocalCoins() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/user_coins.txt');
      if (await file.exists()) {
        final content = (await file.readAsString()).trim();
        final parsed = int.tryParse(content);
        if (parsed != null) {
          coinsNotifier.value = parsed;
          debugPrint(' [CoinManager] Loaded $parsed coins from local storage');
        }
      }
    } catch (e) {
      debugPrint(' [CoinManager] _loadLocalCoins error: $e');
    }
  }

  static Future<void> loadFromFirestore() async {
    await _loadLocalCoins();

    if (Firebase.apps.isEmpty) return;
    try {
      final uid = UserManager.uid;
      if (uid.isEmpty) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        final data = doc.data();
        final savedCoins = (data?['coins'] as num?)?.toInt();
        if (savedCoins != null) {
          coinsNotifier.value = savedCoins;
          await _saveLocalCoins();
          debugPrint(' [CoinManager] Loaded $savedCoins coins from Firestore');
        }
      } else {
        await _syncToFirestore();
        debugPrint(
          ' [CoinManager] First launch — wrote default ${coinsNotifier.value} coins',
        );
      }
    } catch (e) {
      debugPrint(' [CoinManager] loadFromFirestore error (offline?): $e');
    }
  }

  static Future<void> _syncToFirestore() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final uid = UserManager.uid;
      if (uid.isEmpty) return;

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'coins': coinsNotifier.value,
      }, SetOptions(merge: true));

      debugPrint(
        ' [CoinManager] Synced ${coinsNotifier.value} coins to Firestore',
      );
    } catch (e) {
      debugPrint(' [CoinManager] _syncToFirestore error (offline?): $e');
    }
  }
}
