import 'dart:io' show File;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:puckarena/core/services/user_manager.dart';

class TicketManager {
  TicketManager._();

  static final ValueNotifier<int> ticketsNotifier = ValueNotifier<int>(12);

  static int get tickets => ticketsNotifier.value;

  static set tickets(int value) {
    if (ticketsNotifier.value != value) {
      ticketsNotifier.value = value;
      _saveLocalTickets();
      _syncToFirestore();
    }
  }

  static Future<void> addTickets(int amount) async {
    if (amount > 0) {
      ticketsNotifier.value += amount;
      await _saveLocalTickets();
      await _syncToFirestore();
    }
  }

  static Future<bool> spendTickets(int amount) async {
    if (amount <= 0) return true;
    if (ticketsNotifier.value >= amount) {
      ticketsNotifier.value -= amount;
      await _saveLocalTickets();
      await _syncToFirestore();
      return true;
    }
    return false;
  }

  static Future<void> reset([int initial = 12]) async {
    ticketsNotifier.value = initial;
    await _saveLocalTickets();
    await _syncToFirestore();
  }

  static Future<void> _saveLocalTickets() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/user_tickets.txt');
      await file.writeAsString(ticketsNotifier.value.toString());
      debugPrint(' [TicketManager] Saved ${ticketsNotifier.value} tickets to local storage');
    } catch (e) {
      debugPrint(' [TicketManager] _saveLocalTickets error: $e');
    }
  }

  static Future<void> _loadLocalTickets() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/user_tickets.txt');
      if (await file.exists()) {
        final content = (await file.readAsString()).trim();
        final parsed = int.tryParse(content);
        if (parsed != null) {
          ticketsNotifier.value = parsed;
          debugPrint(' [TicketManager] Loaded $parsed tickets from local storage');
        }
      }
    } catch (e) {
      debugPrint(' [TicketManager] _loadLocalTickets error: $e');
    }
  }

  static Future<void> loadFromFirestore() async {
    await _loadLocalTickets();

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
        final savedTickets = (data?['tickets'] as num?)?.toInt() ??
            (data?['notes'] as num?)?.toInt();
        if (savedTickets != null) {
          ticketsNotifier.value = savedTickets;
          await _saveLocalTickets();
          debugPrint(' [TicketManager] Loaded $savedTickets tickets from Firestore');
        }
      } else {
        await _syncToFirestore();
        debugPrint(
            ' [TicketManager] First launch — wrote default ${ticketsNotifier.value} tickets');
      }
    } catch (e) {
      debugPrint(' [TicketManager] loadFromFirestore error (offline?): $e');
    }
  }

  static Future<void> _syncToFirestore() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final uid = UserManager.uid;
      if (uid.isEmpty) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'tickets': ticketsNotifier.value}, SetOptions(merge: true));

      debugPrint(' [TicketManager] Synced ${ticketsNotifier.value} tickets to Firestore');
    } catch (e) {
      debugPrint(' [TicketManager] _syncToFirestore error (offline?): $e');
    }
  }
}
