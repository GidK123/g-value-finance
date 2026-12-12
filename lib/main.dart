import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';

const _appCheckWebSiteKey =
    String.fromEnvironment('FIREBASE_APP_CHECK_WEB_SITE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (kDebugMode) {
      if (kIsWeb && _appCheckWebSiteKey.isEmpty) {
        debugPrint(
            'Skipping web App Check in debug because no site key is set.');
      } else {
        try {
          await _activateAppCheck();
        } catch (error) {
          debugPrint('App Check is unavailable in debug: $error');
        }
      }
    } else {
      if (kIsWeb && _appCheckWebSiteKey.isEmpty) {
        throw StateError(
          'Set FIREBASE_APP_CHECK_WEB_SITE_KEY for the web release build.',
        );
      }
      await _activateAppCheck();
    }
    runApp(const ProviderScope(child: GValueApp()));
  } catch (error, stackTrace) {
    debugPrint('Application startup failed: $error\n$stackTrace');
    runApp(StartupErrorApp(error: error));
  }
}

Future<void> _activateAppCheck() {
  return FirebaseAppCheck.instance.activate(
    androidProvider:
        kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    webProvider: kIsWeb ? ReCaptchaV3Provider(_appCheckWebSiteKey) : null,
  );
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'The app could not initialize Firebase services.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                SelectableText(error.toString(), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
