import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/machine.dart';
import '../models/rental.dart';
import '../services/storage_service.dart';

class RentalException implements Exception {
  final String message;

  const RentalException(this.message);

  @override
  String toString() => message;
}

class RentalVM extends ChangeNotifier {
  final FirebaseFirestore _firestore;
  final StorageService _storage;

  RentalVM({
    required FirebaseFirestore firestore,
    required StorageService storage,
  })  : _firestore = firestore,
        _storage = storage;

  List<Rental> _items = [];
  String? _userId;
  int _loadGeneration = 0;
  bool loading = false;
  String? error;

  List<Rental> get active => _items.where((r) => !r.completed).toList();
  List<Rental> get history => _items.where((r) => r.completed).toList();
  Rental byId(String id) => _items.firstWhere((r) => r.id == id);

  void setUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _items = [];
    error = null;
    loading = false;
    _loadGeneration++;
    notifyListeners();
    if (userId != null) unawaited(load());
  }

  Future<void> load() async {
    final userId = _userId;
    if (userId == null) return;

    final generation = ++_loadGeneration;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final snapshot = await _rentalsFor(userId)
          .orderBy('createdAt', descending: true)
          .get();
      if (generation != _loadGeneration) return;
      _items = snapshot.docs
          .map((document) => Rental.fromJson({
                ...document.data(),
                'id': document.id,
              }))
          .toList();
      await _saveCache(userId);
    } on FirebaseException catch (exception) {
      if (generation != _loadGeneration) return;
      error = exception.message ?? 'No se pudieron cargar tus rentas.';
      _loadCache(userId);
    } finally {
      if (generation == _loadGeneration) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<Rental> create({
    required Machine machine,
    required bool withOperator,
    required int days,
    required String address,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw const RentalException('Inicia sesión para guardar una renta.');
    }

    try {
      final machineDocument =
          await _firestore.collection('machines').doc(machine.id).get();
      if (!machineDocument.exists) {
        throw const RentalException(
          'El equipo ya no está en el catálogo de Firestore; no se guardó la solicitud.',
        );
      }
    } on FirebaseException catch (exception) {
      throw RentalException(
        exception.message ?? 'No se pudo verificar el equipo en Firestore.',
      );
    }

    final collection = _rentalsFor(userId);
    final reference = collection.doc();
    final rental = Rental(
      id: reference.id,
      machineId: machine.id,
      address: address,
      withOperator: withOperator,
      days: days,
      total: machine.totalFor(days, withOperator),
    );
    try {
      await reference.set({
        ...rental.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (exception) {
      throw RentalException(
        exception.message ?? 'No se pudo guardar la renta en Firestore.',
      );
    }

    if (_userId == userId) {
      _items.insert(0, rental);
      await _saveCache(userId);
      notifyListeners();
    }
    return rental;
  }

  Future<void> completeCheckIn(String id) async {
    final userId = _userId;
    if (userId == null) {
      throw const RentalException('Inicia sesión para actualizar el check-in.');
    }
    final rental = byId(id);
    try {
      await _rentalsFor(userId).doc(id).update({'step': 4});
    } on FirebaseException catch (exception) {
      throw RentalException(
        exception.message ?? 'No se pudo guardar el check-in en Firestore.',
      );
    }
    rental.step = 4;
    await _saveCache(userId);
    notifyListeners();
  }

  CollectionReference<Map<String, dynamic>> _rentalsFor(String userId) =>
      _firestore.collection('users').doc(userId).collection('rentals');

  Future<void> _saveCache(String userId) => _storage.setString(
        'rentals_$userId',
        jsonEncode(_items.map((rental) => rental.toJson()).toList()),
      );

  void _loadCache(String userId) {
    final raw = _storage.getString('rentals_$userId');
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _items = decoded
          .map((item) => Rental.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    } on FormatException {
      error = 'La copia local de tus rentas está dañada.';
    } on TypeError {
      error = 'La copia local de tus rentas tiene un formato inesperado.';
    }
  }
}
