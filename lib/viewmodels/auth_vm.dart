import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthVM extends ChangeNotifier {
  final AuthService _svc;
  late final StreamSubscription<String?> _authSubscription;

  AuthVM(this._svc) {
    _authSubscription = _svc.userIdChanges.listen((_) => notifyListeners());
  }

  bool loading = false;
  String? error;

  bool get isLoggedIn => _svc.userId != null;
  String? get userId => _svc.userId;
  String get email => _svc.currentUser ?? '';
  String get name => _svc.currentName ?? '';

  Future<bool> login(String e, String p) => _run(() => _svc.login(e, p));
  Future<bool> register(String n, String e, String p) =>
      _run(() => _svc.register(n, e, p));

  Future<void> logout() async {
    error = null;
    try {
      await _svc.logout();
    } on AuthException catch (exception) {
      error = exception.message;
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  Future<bool> _run(Future<void> Function() f) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await f();
      return true;
    } on AuthException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
    return false;
  }
}
