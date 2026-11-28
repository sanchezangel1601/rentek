import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'storage_service.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

/// Contrato de autenticación. Hoy: MockAuthService (local).
/// Para producción crea FirebaseAuthService implements AuthService (ver README).
abstract class AuthService {
  String? get currentUser;
  String? get currentName;
  Future<void> login(String email, String password);
  Future<void> register(String name, String email, String password);
  Future<void> logout();
}

class MockAuthService implements AuthService {
  final StorageService _s;
  int _failed = 0; // bloqueo por fuerza bruta (OWASP M3)
  MockAuthService(this._s);

  // La contraseña NUNCA se guarda en texto plano (OWASP M9).
  String _hash(String email, String pass) =>
      sha256.convert(utf8.encode('rentek:$email:$pass')).toString();

  Map<String, dynamic> get _users =>
      jsonDecode(_s.getString('users') ?? '{}') as Map<String, dynamic>;

  @override
  String? get currentUser => _s.getString('session');

  @override
  String? get currentName => _s.getString('session_name');

  @override
  Future<void> login(String email, String password) async {
    if (_failed >= 5) {
      throw AuthException('Demasiados intentos. Intenta más tarde.');
    }
    final e = email.trim().toLowerCase();
    final u = _users[e] as Map<String, dynamic>?;
    if (u == null || u['h'] != _hash(e, password)) {
      _failed++;
      throw AuthException('Correo o contraseña incorrectos');
    }
    _failed = 0;
    await _s.setString('session', e);
    await _s.setString('session_name', u['n'] as String);
  }

  @override
  Future<void> register(String name, String email, String password) async {
    final e = email.trim().toLowerCase();
    final users = _users;
    if (users.containsKey(e)) throw AuthException('Ese correo ya está registrado');
    users[e] = {'h': _hash(e, password), 'n': name.trim()};
    await _s.setString('users', jsonEncode(users));
    await _s.setString('session', e);
    await _s.setString('session_name', name.trim());
  }

  @override
  Future<void> logout() async {
    await _s.remove('session');
    await _s.remove('session_name');
  }
}
