import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class MachineApiException implements Exception {
  final String message;
  const MachineApiException(this.message);

  @override
  String toString() => message;
}

class MachineApiService {
  static const defaultBaseUrl = String.fromEnvironment(
    'RENTEK_API_BASE_URL',
    defaultValue: '',
  );

  final http.Client _client;
  late final Uri? _machinesUri;

  MachineApiService({
    String baseUrl = defaultBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client() {
    final normalized = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (normalized.isEmpty) {
      _machinesUri = null;
      return;
    }

    final uri = Uri.tryParse('$normalized/machines');
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      throw ArgumentError.value(baseUrl, 'baseUrl', 'URL de API inválida');
    }
    _machinesUri = uri;
  }

  bool get isConfigured => _machinesUri != null;

  Future<List<Map<String, dynamic>>> listMachines() async {
    final uri = _machinesUri;
    if (uri == null) {
      throw const MachineApiException('La URL del API no está configurada.');
    }

    late final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const MachineApiException(
        'El servidor tardó demasiado en responder. Revisa la conexión e inténtalo de nuevo.',
      );
    } on SocketException {
      throw const MachineApiException(
        'No se pudo conectar con el servidor. Revisa la dirección del API y la conexión.',
      );
    } on http.ClientException {
      throw const MachineApiException(
        'No se pudo conectar con el servidor. Revisa la dirección del API y la conexión.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MachineApiException(
        'El servidor respondió con error HTTP ${response.statusCode}.',
      );
    }

    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const MachineApiException(
        'El servidor devolvió una respuesta que no es JSON válido.',
      );
    }

    if (decoded is! List) {
      throw const MachineApiException(
        'El servidor devolvió un catálogo con formato inesperado.',
      );
    }

    final machines = <Map<String, dynamic>>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const MachineApiException(
          'El servidor devolvió un equipo con formato inesperado.',
        );
      }
      machines.add(item);
    }
    return machines;
  }
}
