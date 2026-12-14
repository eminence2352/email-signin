import 'dart:async';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';

enum AuthStep { email, code }

class AuthController extends ChangeNotifier {
  AuthController(this.service) : user = service.currentUser {
    _subscription = service.authStateChanges.listen((value) {
      user = value;
      if (value != null) { _timer?.cancel(); delivery = null; }
      notifyListeners();
    });
  }
  final EmailAuthService service;
  late final StreamSubscription<SessionUser?> _subscription;
  Timer? _timer;
  bool _disposed = false;
  SessionUser? user;
  AuthStep step = AuthStep.email;
  String email = '';
  CodeDelivery? delivery;
  bool busy = false;
  String? error;
  int get resendSeconds => _secondsUntil(delivery?.resendAt);
  int get expirySeconds => _secondsUntil(delivery?.expiresAt);
  int _secondsUntil(DateTime? time) => time == null ? 0 :
      (time.difference(DateTime.now()).inMilliseconds / 1000).ceil().clamp(0, 600);

  Future<bool> requestCode(String address) => _perform(() async {
    final normalized = address.trim().toLowerCase();
    final result = await service.sendCode(normalized);
    if (_disposed) return;
    email = normalized;
    delivery = result;
    step = AuthStep.code;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (expirySeconds == 0 && resendSeconds == 0) _timer?.cancel();
      notifyListeners();
    });
  });
  Future<bool> verifyCode(String code) => _perform(() async {
    if (delivery == null || expirySeconds == 0) throw const AuthFailure('This code has expired. Request a new one.');
    await service.verifyCode(email: email, challengeId: delivery!.challengeId, code: code);
  });
  Future<bool> resendCode() async {
    if (resendSeconds > 0) return false;
    return requestCode(email);
  }
  void changeEmail() {
    if (busy) return;
    step = AuthStep.email;
    error = null;
    notifyListeners();
  }
  Future<bool> signOut() => _perform(() async {
    await service.signOut();
    if (_disposed) return;
    _timer?.cancel();
    delivery = null;
    step = AuthStep.email;
    email = '';
  });
  Future<bool> _perform(Future<void> Function() action) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthFailure catch (failure) {
      error = failure.message;
      return false;
    } catch (_) {
      error = 'Could not connect. Please try again.';
      return false;
    } finally {
      if (!_disposed) { busy = false; notifyListeners(); }
    }
  }
  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _subscription.cancel();
    service.dispose();
    super.dispose();
  }
}
