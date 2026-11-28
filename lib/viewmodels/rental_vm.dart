import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/machine.dart';
import '../models/rental.dart';
import '../services/storage_service.dart';

class RentalVM extends ChangeNotifier {
  final StorageService _s;
  RentalVM(this._s);
  List<Rental> _items = [];

  List<Rental> get active => _items.where((r) => !r.completed).toList();
  List<Rental> get history => _items.where((r) => r.completed).toList();
  Rental byId(String id) => _items.firstWhere((r) => r.id == id);

  void load() {
    final raw = _s.getString('rentals');
    if (raw != null) {
      _items = (jsonDecode(raw) as List)
          .map((e) => Rental.fromJson(e as Map<String, dynamic>))
          .toList();
    }
  }

  Future<Rental> create({
    required Machine machine,
    required bool withOperator,
    required int days,
    required String address,
  }) async {
    final r = Rental(
      id: 'ORD-${9000 + _items.length + 428}',
      machineId: machine.id,
      address: address,
      withOperator: withOperator,
      days: days,
      total: machine.totalFor(days, withOperator),
    );
    _items.insert(0, r);
    await _save();
    notifyListeners();
    return r;
  }

  Future<void> completeCheckIn(String id) async {
    byId(id).step = 4;
    await _save();
    notifyListeners();
  }

  Future<void> _save() =>
      _s.setString('rentals', jsonEncode(_items.map((e) => e.toJson()).toList()));
}
