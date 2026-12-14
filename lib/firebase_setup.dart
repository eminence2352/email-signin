import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'firebase_options.dart';

const functionsRegion = String.fromEnvironment('FUNCTIONS_REGION', defaultValue: 'us-central1');

Future<void> initializeFirebase() async {
  const useEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  if (useEmulators) {
    await Firebase.initializeApp(options: const FirebaseOptions(
      apiKey: 'demo-api-key', appId: '1:123456789:web:demo',
      messagingSenderId: '123456789', projectId: 'demo-email-signin',
    ));
    const host = String.fromEnvironment('FIREBASE_EMULATOR_HOST', defaultValue: 'localhost');
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFunctions.instanceFor(region: functionsRegion).useFunctionsEmulator(host, 5001);
    return;
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  const siteKey = String.fromEnvironment('RECAPTCHA_SITE_KEY');
  if (kIsWeb && siteKey.isEmpty) throw StateError('Supply RECAPTCHA_SITE_KEY for web App Check.');
  await FirebaseAppCheck.instance.activate(
    webProvider: kIsWeb ? ReCaptchaV3Provider(siteKey) : null,
    androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
  );
}
