import 'package:shared_preferences/shared_preferences.dart';

/// Almacenamiento local offline (SharedPreferences).
class StorageService {
  final SharedPreferences _p;
  StorageService(this._p);
  String? getString(String k) => _p.getString(k);
  Future<void> setString(String k, String v) => _p.setString(k, v);
  Future<void> remove(String k) => _p.remove(k);
}
