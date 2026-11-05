import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBx8Fj2W3mSHUOGU7Q4u3sHQyr2jNe9P4s',
    appId: '1:454977081910:web:95ec46e4feeb0d565a3e97',
    messagingSenderId: '454977081910',
    projectId: 'puck-arena-7eace',
    authDomain: 'puck-arena-7eace.firebaseapp.com',
    storageBucket: 'puck-arena-7eace.firebasestorage.app',
    databaseURL: 'https://puck-arena-7eace-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBx8Fj2W3mSHUOGU7Q4u3sHQyr2jNe9P4s',
    appId: '1:454977081910:android:95ec46e4feeb0d565a3e97',
    messagingSenderId: '454977081910',
    projectId: 'puck-arena-7eace',
    storageBucket: 'puck-arena-7eace.firebasestorage.app',
    databaseURL: 'https://puck-arena-7eace-default-rtdb.firebaseio.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBx8Fj2W3mSHUOGU7Q4u3sHQyr2jNe9P4s',
    appId: '1:454977081910:ios:95ec46e4feeb0d565a3e97',
    messagingSenderId: '454977081910',
    projectId: 'puck-arena-7eace',
    storageBucket: 'puck-arena-7eace.firebasestorage.app',
    databaseURL: 'https://puck-arena-7eace-default-rtdb.firebaseio.com',
  );
}
