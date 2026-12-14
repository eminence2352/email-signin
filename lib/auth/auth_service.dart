import 'dart:async';

class SessionUser {
  const SessionUser({required this.email});
  final String email;
}

class CodeDelivery {
  const CodeDelivery({required this.challengeId, required this.expiresAt, required this.resendAt});
  final String challengeId;
  final DateTime expiresAt;
  final DateTime resendAt;
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
}

abstract class EmailAuthService {
  SessionUser? get currentUser;
  Stream<SessionUser?> get authStateChanges;
  Future<CodeDelivery> sendCode(String email);
  Future<void> verifyCode({required String email, required String challengeId, required String code});
  Future<void> signOut();
  void dispose() {}
}

/// Explicit UI preview only. Never connects to Firebase or sends mail.
class DemoAuthService extends EmailAuthService {
  final _changes = StreamController<SessionUser?>.broadcast();
  SessionUser? _user;
  String? _email;
  CodeDelivery? _delivery;
  int _attempts = 0;
  @override
  SessionUser? get currentUser => _user;
  @override
  Stream<SessionUser?> get authStateChanges => _changes.stream;
  @override
  Future<CodeDelivery> sendCode(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final now = DateTime.now();
    if (_email == email && _delivery != null && now.isBefore(_delivery!.resendAt)) {
      throw const AuthFailure('Please wait before requesting another code.');
    }
    _email = email;
    _attempts = 0;
    return _delivery = CodeDelivery(
      challengeId: now.microsecondsSinceEpoch.toString(),
      expiresAt: now.add(const Duration(minutes: 10)),
      resendAt: now.add(const Duration(seconds: 60)),
    );
  }
  @override
  Future<void> verifyCode({required String email, required String challengeId, required String code}) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (_delivery == null || _email != email || _delivery!.challengeId != challengeId ||
        !DateTime.now().isBefore(_delivery!.expiresAt) || _attempts >= 5) {
      throw const AuthFailure('This code has expired. Request a new one.');
    }
    _attempts++;
    if (code != '123456') throw const AuthFailure('That code is incorrect. In preview, use 123456.');
    _delivery = null;
    _user = SessionUser(email: email);
    _changes.add(_user);
  }
  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }
  @override
  void dispose() => _changes.close();
}
