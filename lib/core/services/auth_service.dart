import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:puckarena/core/services/coin_manager.dart';
import 'package:puckarena/core/services/ticket_manager.dart';
import 'package:puckarena/core/services/user_manager.dart';

class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static bool get isLoggedIn =>
      _auth.currentUser != null && !_auth.currentUser!.isAnonymous;

  static User? get currentUser => _auth.currentUser;

  /// Sign up with Username, Email, and Password.
  /// Saves username to Firebase Auth display name, Firestore `users/{uid}`,
  /// Realtime Database `users/{uid}`, and UserManager.
  static Future<User> signUpWithEmail({
    required String username,
    required String email,
    required String password,
  }) async {
    final cleanUsername = username.trim();
    final cleanEmail = email.trim();

    final cred = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final user = cred.user!;

    // 1. Update Firebase Auth Display Name so it shows in Firebase Console
    await user.updateDisplayName(cleanUsername);

    // 2. Set UserManager state
    UserManager.uidNotifier.value = user.uid;
    await UserManager.setUsername(cleanUsername);

    // 3. Save to Firestore users/{uid}
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'username': cleanUsername,
        'email': cleanEmail,
        'uid': user.uid,
        'coins': CoinManager.coins,
        'tickets': TicketManager.tickets,
        'trophies': UserManager.trophies,
        'totalMatches': 0,
        'gameWins': 0,
        'gameLoses': 0,
        'winStreak': 0,
        'highestWinStreak': 0,
        'authProvider': 'password',
        'isOnline': true,
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore save user on signUp error: $e');
    }

    // 4. Save to Realtime Database users/{uid}
    try {
      await FirebaseDatabase.instance.ref('users/${user.uid}').update({
        'username': cleanUsername,
        'email': cleanEmail,
        'uid': user.uid,
        'coins': CoinManager.coins,
        'tickets': TicketManager.tickets,
        'trophies': UserManager.trophies,
        'isOnline': true,
        'lastSeen': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('Realtime DB save user on signUp error: $e');
    }

    // 5. Link hardware device to this user ID
    try {
      final devId = await UserManager.getDeviceId();
      await FirebaseFirestore.instance.collection('devices').doc(devId).set({
        'uid': user.uid,
        'deviceId': devId,
        'username': cleanUsername,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Device mapping on signUp error: $e');
    }

    return user;
  }

  /// Log in with either Username or Email, and Password.
  static Future<User> logInWithUsernameOrEmail({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim();
    String emailToUse = cleanId;

    // If identifier doesn't look like an email, lookup email by username in Firestore
    if (!cleanId.contains('@')) {
      try {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('username', isEqualTo: cleanId)
            .limit(1)
            .get();

        if (query.docs.isNotEmpty && query.docs.first.data()['email'] != null) {
          emailToUse = query.docs.first.data()['email'].toString().trim();
        }
      } catch (e) {
        debugPrint('Firestore username to email lookup: $e');
      }
    }

    final cred = await _auth.signInWithEmailAndPassword(
      email: emailToUse,
      password: password,
    );

    final user = cred.user!;
    UserManager.uidNotifier.value = user.uid;

    // Restore username and cloud profile
    String usernameFound = cleanId.contains('@') ? '' : cleanId;
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        if (data['username'] != null &&
            data['username'].toString().trim().isNotEmpty) {
          usernameFound = data['username'].toString().trim();
        }
      }
    } catch (e) {
      debugPrint('Firestore fetch profile on login: $e');
    }

    if (usernameFound.isEmpty &&
        user.displayName != null &&
        user.displayName!.isNotEmpty) {
      usernameFound = user.displayName!.trim();
    }

    if (usernameFound.isNotEmpty) {
      await user.updateDisplayName(usernameFound);
      await UserManager.setUsername(usernameFound);
    }

    // Refresh coins & tickets from Firestore
    await CoinManager.loadFromFirestore();
    await TicketManager.loadFromFirestore();

    // Update presence
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}

    return user;
  }

  /// Sign In or Sign Up with Google.
  /// Uses official GoogleSignIn on mobile (showing device Google accounts)
  /// and signInWithPopup on Web.
  static Future<User> signInWithGoogle() async {
    UserCredential cred;

    if (kIsWeb) {
      final GoogleAuthProvider provider = GoogleAuthProvider();
      provider.addScope('email');
      provider.addScope('profile');
      cred = await _auth.signInWithPopup(provider);
    } else {
      // Native device Google Account Picker
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
      );

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(
          code: 'popup-closed-by-user',
          message: 'Google Sign-In cancelled.',
        );
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      cred = await _auth.signInWithCredential(credential);
    }

    final user = cred.user!;
    UserManager.uidNotifier.value = user.uid;

    // Check if user already exists with an existing username
    String chosenUsername = '';
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists && doc.data() != null && doc.data()!['username'] != null) {
        chosenUsername = doc.data()!['username'].toString().trim();
      }
    } catch (e) {
      debugPrint('Firestore check existing user for Google sign-in: $e');
    }

    if (chosenUsername.isEmpty) {
      if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
        chosenUsername = user.displayName!
            .trim()
            .replaceAll(' ', '_')
            .toUpperCase();
      } else if (user.email != null && user.email!.isNotEmpty) {
        chosenUsername = user.email!
            .split('@')
            .first
            .replaceAll('.', '_')
            .toUpperCase();
      } else {
        chosenUsername = 'PLAYER_${user.uid.substring(0, 5)}';
      }
    }

    // Update Firebase Auth Display Name
    await user.updateDisplayName(chosenUsername);
    await UserManager.setUsername(chosenUsername);

    // Save/merge to Firestore
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'username': chosenUsername,
        'email': user.email ?? '',
        'uid': user.uid,
        'photoUrl': user.photoURL,
        'authProvider': 'google',
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Firestore save Google user error: $e');
    }

    // Save to Realtime Database
    try {
      await FirebaseDatabase.instance.ref('users/${user.uid}').update({
        'username': chosenUsername,
        'email': user.email ?? '',
        'uid': user.uid,
        'photoUrl': user.photoURL,
        'isOnline': true,
        'lastSeen': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint('RTDB save Google user error: $e');
    }

    // Device link
    try {
      final devId = await UserManager.getDeviceId();
      await FirebaseFirestore.instance.collection('devices').doc(devId).set({
        'uid': user.uid,
        'deviceId': devId,
        'username': chosenUsername,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}

    await CoinManager.loadFromFirestore();
    await TicketManager.loadFromFirestore();

    return user;
  }

  /// Sends a password reset email.
  static Future<void> sendPasswordReset(String email) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw FirebaseAuthException(
        code: 'invalid-email',
        message: 'Please enter a valid email address.',
      );
    }
    await _auth.sendPasswordResetEmail(email: cleanEmail);
  }

  /// Signs out of Firebase Auth and Google Sign-In.
  static Future<void> signOut() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'isOnline': false,
              'lastSeen': FieldValue.serverTimestamp(),
            });
      }
    } catch (_) {}
    try {
      if (!kIsWeb) {
        await GoogleSignIn().signOut();
      }
    } catch (_) {}
    await _auth.signOut();
  }
}
