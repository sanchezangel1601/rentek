import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/machine.dart';
import 'storage_service.dart';

enum CatalogSource { demo, firestore, cache }

class MachineCatalogException implements Exception {
  final String message;

  const MachineCatalogException(this.message);

  @override
  String toString() => message;
}

class CatalogLoadResult {
  final List<Machine> machines;
  final CatalogSource source;
  final String? warning;

  const CatalogLoadResult({
    required this.machines,
    required this.source,
    this.warning,
  });
}

class MachineCatalogRepository {
  static const _cacheKey = 'machine_catalog_v1';

  final StorageService _storage;
  final FirebaseFirestore _firestore;

  MachineCatalogRepository({
    required FirebaseFirestore firestore,
    required StorageService storage,
  })  : _firestore = firestore,
        _storage = storage;

  Future<CatalogLoadResult> load() async {
    try {
      final snapshot = await _firestore.collection('machines').get();
      final rows = snapshot.docs
          .map((document) => {
                ...document.data(),
                'id': document.id,
              })
          .toList(growable: false);
      final machines = _mapMachines(rows);
      await _storage.setString(_cacheKey, jsonEncode(rows));
      return CatalogLoadResult(
        machines: machines,
        source: CatalogSource.firestore,
      );
    } on FirebaseException catch (error) {
      return _loadCacheOrThrow(
        error.message ?? 'No se pudo cargar el catálogo de Firestore.',
      );
    } on FormatException {
      return _loadCacheOrThrow(
        'Firestore devolvió datos de maquinaria con formato inesperado.',
      );
    }
  }

  CatalogLoadResult _loadCacheOrThrow(String message) {
    final cachedJson = _storage.getString(_cacheKey);
    if (cachedJson == null) {
      throw MachineCatalogException(message);
    }

    try {
      final decoded = jsonDecode(cachedJson);
      if (decoded is! List) {
        throw const FormatException('El catálogo guardado no es una lista.');
      }
      final rows = <Map<String, dynamic>>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Un equipo guardado no es válido.');
        }
        rows.add(item);
      }
      return CatalogLoadResult(
        machines: _mapMachines(rows),
        source: CatalogSource.cache,
        warning: message,
      );
    } on FormatException {
      throw MachineCatalogException(
        '$message La caché local del catálogo está dañada; vuelve a conectarte al servidor.',
      );
    }
  }

  List<Machine> _mapMachines(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      throw const FormatException('El catálogo no contiene equipos.');
    }
    return rows.map(_mapMachine).toList(growable: false);
  }

  Machine _mapMachine(Map<String, dynamic> row) {
    final rates = row['rates'];
    if (rates is! List) {
      throw const FormatException('Faltan las tarifas de un equipo.');
    }
    final dailyRate =
        rates.cast<dynamic>().whereType<Map<String, dynamic>>().where(
              (rate) => rate['period'] == 'day',
            );
    if (dailyRate.isEmpty) {
      throw const FormatException('Un equipo no tiene tarifa diaria.');
    }

    final id = row['id'];
    final name = row['name'];
    final category = row['category'];
    if (id is! String || name is! String || category is! String) {
      throw const FormatException('Faltan los datos principales de un equipo.');
    }

    final brand = row['brand'];
    final specifications = row['specifications'];
    final operatorFee = row['operatorFee'];
    return Machine(
      id,
      name,
      brand == 'Caterpillar'
          ? 'CAT'
          : brand is String
              ? brand
              : 'Sin marca',
      category,
      _asInt(dailyRate.first['amount']),
      operatorFee == null ? 1500 : _asInt(operatorFee),
      _formatSpecifications(specifications),
      _iconForCategory(category),
    );
  }

  int _asInt(dynamic value) {
    if (value is num && value.isFinite && value >= 0) {
      return value.round();
    }
    if (value is String) {
      final parsed = num.tryParse(value);
      if (parsed != null && parsed.isFinite && parsed >= 0) {
        return parsed.round();
      }
    }
    throw const FormatException('Una tarifa del catálogo no es válida.');
  }

  List<String> _formatSpecifications(dynamic value) {
    if (value is! Map<String, dynamic>) {
      return const [];
    }
    return value.entries.map((entry) {
      final displayValue = entry.value;
      return switch (entry.key) {
        'operatingWeightTons' => '$displayValue ton',
        'maxDigDepthM' => '$displayValue m profundidad',
        'bucketCapacityM3' => '$displayValue m³ cucharón',
        'maxLoadTons' => '$displayValue ton carga',
        'maxBoomLengthM' => '$displayValue m alcance',
        'terrain' => '$displayValue',
        _ => '${_humanize(entry.key)}: $displayValue',
      };
    }).toList(growable: false);
  }

  String _humanize(String value) => value
      .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match[1]}')
      .replaceFirstMapped(
          RegExp(r'^[a-z]'), (match) => match[0]!.toUpperCase());

  IconData _iconForCategory(String category) {
    final normalized = category.toLowerCase();
    if (normalized.contains('grúa')) return Icons.precision_manufacturing;
    if (normalized.contains('cargador') || normalized.contains('retro')) {
      return Icons.agriculture;
    }
    if (normalized.contains('plataforma') || normalized.contains('elevación')) {
      return Icons.height;
    }
    return Icons.construction;
  }
}
