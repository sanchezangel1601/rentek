import 'package:firebase_auth/firebase_auth.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

/// Authentication contract backed by Firebase Authentication.
abstract class AuthService {
  String? get userId;
  String? get currentUser;
  String? get currentName;
  Stream<String?> get userIdChanges;
  Future<void> login(String email, String password);
  Future<void> register(String name, String email, String password);
  Future<void> logout();
}

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;

  FirebaseAuthService(this._auth);

  @override
  String? get userId => _auth.currentUser?.uid;

  @override
  String? get currentUser => _auth.currentUser?.email;

  @override
  String? get currentName => _auth.currentUser?.displayName;

  @override
  Stream<String?> get userIdChanges =>
      _auth.authStateChanges().map((user) => user?.uid).distinct();

  @override
  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageFor(error.code));
    }
  }

  @override
  Future<void> register(String name, String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.updateDisplayName(name.trim());
      await credential.user?.reload();
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageFor(error.code));
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthException(_messageFor(error.code));
    }
  }

  String _messageFor(String code) => switch (code) {
        'invalid-email' => 'El correo no tiene un formato válido.',
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' =>
          'Correo o contraseña incorrectos.',
        'email-already-in-use' => 'Ese correo ya está registrado.',
        'weak-password' => 'La contraseña no cumple los requisitos.',
        'network-request-failed' =>
          'No se pudo conectar con Firebase. Revisa tu conexión.',
        'too-many-requests' =>
          'Demasiados intentos. Intenta de nuevo más tarde.',
        _ => 'Firebase no pudo completar la autenticación ($code).',
      };
}
