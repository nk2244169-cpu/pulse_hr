import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyCxv1BwCy6Dvv93EYzycLotTdgTESPOgos",
    appId: "1:378112577393:android:9559933c41ff3b727fb0d0",
    messagingSenderId: '1234567890',
    projectId: "pulsehr-75d17",                 // Yahan Project ID daalein
    storageBucket: "pulsehr-75d17.firebasestorage.app"
  );
}
