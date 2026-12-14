import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../firebase_setup.dart';
import 'auth_service.dart';

class FirebaseEmailAuthService extends EmailAuthService {
  final _auth = FirebaseAuth.instance;
  final _functions = FirebaseFunctions.instanceFor(region: functionsRegion);
  SessionUser? _session(User? user) => user == null ? null : SessionUser(email: user.email ?? '');
  @override
  SessionUser? get currentUser => _session(_auth.currentUser);
  @override
  Stream<SessionUser?> get authStateChanges => _auth.authStateChanges().map(_session);
  @override
  Future<CodeDelivery> sendCode(String email) async {
    try {
      final result = await _functions.httpsCallable('sendEmailCode').call<Object?>({'email': email});
      final data = Map<String, dynamic>.from(result.data! as Map);
      return CodeDelivery(
        challengeId: data['challengeId'] as String,
        expiresAt: DateTime.fromMillisecondsSinceEpoch((data['expiresAt'] as num).toInt()),
        resendAt: DateTime.fromMillisecondsSinceEpoch((data['resendAt'] as num).toInt()),
      );
    } on FirebaseFunctionsException catch (error) {
      throw AuthFailure(_functionMessage(error));
    }
  }
  @override
  Future<void> verifyCode({required String email, required String challengeId, required String code}) async {
    try {
      final result = await _functions.httpsCallable('verifyEmailCode').call<Object?>({
        'email': email, 'challengeId': challengeId, 'code': code,
      });
      final data = Map<String, dynamic>.from(result.data! as Map);
      await _auth.signInWithCustomToken(data['token'] as String);
    } on FirebaseFunctionsException catch (error) {
      throw AuthFailure(_functionMessage(error));
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(switch (error.code) {
        'network-request-failed' => 'Check your connection and request a new code.',
        'user-disabled' => 'This account is disabled. Contact your administrator.',
        _ => 'We could not finish signing in. Please request a new code.',
      });
    }
  }
  String _functionMessage(FirebaseFunctionsException error) => switch (error.code) {
    'invalid-argument' => 'Check your email and enter a six-digit code.',
    'resource-exhausted' => error.message ?? 'Too many attempts. Please try later.',
    'unauthenticated' => 'App verification failed. Check your Firebase App Check setup.',
    'permission-denied' => error.message ?? 'This sign-in request was not allowed.',
    'failed-precondition' => error.message ?? 'Request a new code to continue.',
    'unavailable' => 'Could not reach the email service. Try again in a minute.',
    'deadline-exceeded' => 'The request timed out. Please try again.',
    'not-found' => 'The sign-in service is not deployed yet.',
    _ => 'Something went wrong. Please try again.',
  };
  @override
  Future<void> signOut() => _auth.signOut();
}
