import 'package:flutter/material.dart';
import 'app.dart';
import 'auth/auth_service.dart';
import 'auth/firebase_auth_service.dart';
import 'firebase_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const demo = bool.fromEnvironment('DEMO_MODE');
  if (demo) {
    runApp(RelayApp(authService: DemoAuthService(), isDemo: true));
    return;
  }
  try {
    await initializeFirebase();
    runApp(RelayApp(authService: FirebaseEmailAuthService()));
  } catch (_) {
    // Never silently substitute a demo session for real authentication.
    runApp(const SetupRequiredApp());
  }
}
