// File generated manually for G-Value Siti Finance
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      default:
        throw UnsupportedError(
          'Firebase options are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB5AmHfSIZFarj5HYli3ZuNUvGR2iMhqLg',
    appId: '1:557065774008:web:c44c8e418e409fd6ab254d',
    messagingSenderId: '557065774008',
    projectId: 'g-value-finance',
    authDomain: 'g-value-finance.firebaseapp.com',
    storageBucket: 'g-value-finance.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB5AmHfSIZFarj5HYli3ZuNUvGR2iMhqLg',
    appId: '1:557065774008:android:1241409a0fc5ad4fab254d',
    messagingSenderId: '557065774008',
    projectId: 'g-value-finance',
    storageBucket: 'g-value-finance.firebasestorage.app',
  );
}