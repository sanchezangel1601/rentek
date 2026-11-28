import 'package:permission_handler/permission_handler.dart';

/// Permisos en tiempo de ejecución: cámara (check-in) y ubicación (GPS).
class PermissionService {
  Future<bool> camera() async => (await Permission.camera.request()).isGranted;
  Future<bool> location() async =>
      (await Permission.locationWhenInUse.request()).isGranted;
}
