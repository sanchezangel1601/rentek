import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';

class AuthVM extends ChangeNotifier {
  final AuthService _svc;
  AuthVM(this._svc);

  bool loading = false;
  String? error;

  bool get isLoggedIn => _svc.currentUser != null;
  String get email => _svc.currentUser ?? '';
  String get name => _svc.currentName ?? '';

  Future<bool> login(String e, String p) => _run(() => _svc.login(e, p));
  Future<bool> register(String n, String e, String p) =>
      _run(() => _svc.register(n, e, p));

  Future<void> logout() async {
    await _svc.logout();
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() f) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await f();
      loading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Error inesperado';
    }
    loading = false;
    notifyListeners();
    return false;
  }
}
