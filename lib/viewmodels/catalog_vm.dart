import 'package:flutter/foundation.dart';
import '../models/machine.dart';
import '../services/machine_catalog_repository.dart';
import '../services/pixabay_service.dart';

class CatalogVM extends ChangeNotifier {
  final PixabayService? _imageService;
  final MachineCatalogRepository? _machineRepository;

  CatalogVM({
    PixabayService? imageService,
    MachineCatalogRepository? machineRepository,
  })  : _imageService = imageService,
        _machineRepository = machineRepository;

  String _query = '';
  String _brand = 'Todos';
  String? _taskId;
  List<Machine> _machines = kMachines;
  bool machinesLoading = false;
  bool _machinesLoaded = false;
  String? catalogError;
  CatalogSource catalogSource = CatalogSource.demo;
  List<PixabayImage> images = const [];
  bool imagesLoading = false;
  bool _imagesLoaded = false;
  String? imagesError;

  String get brand => _brand;
  String? get taskId => _taskId;
  List<String> get brands {
    final available = _machines.map((machine) => machine.brand).toSet().toList()
      ..sort();
    return ['Todos', ...available];
  }

  bool get canRetryCatalog => _machineRepository != null && !machinesLoading;

  List<Machine> get filtered {
    final q = _query.toLowerCase();
    return _machines
        .where((m) =>
            (_brand == 'Todos' || m.brand == _brand) &&
            (m.name.toLowerCase().contains(q) ||
                m.brand.toLowerCase().contains(q)))
        .toList();
  }

  JobTask? get task =>
      _taskId == null ? null : kTasks.firstWhere((t) => t.id == _taskId);
  Machine? get recommended {
    if (catalogError != null) return null;
    final selectedTask = task;
    if (selectedTask == null) return null;
    for (final machine in _machines) {
      if (machine.id == selectedTask.machineId) return machine;
    }
    return machineById(selectedTask.machineId);
  }

  Machine machineForId(String id) {
    for (final machine in _machines) {
      if (machine.id == id) return machine;
    }
    if (catalogError == null && catalogSource == CatalogSource.demo) {
      return machineById(id);
    }
    throw StateError('No se encontró el equipo $id en el catálogo cargado.');
  }

  Future<void> loadMachines({bool retry = false}) async {
    if (machinesLoading || (_machinesLoaded && !retry)) return;
    final repository = _machineRepository;
    if (repository == null) {
      _machinesLoaded = true;
      return;
    }

    machinesLoading = true;
    catalogError = null;
    notifyListeners();
    try {
      final result = await repository.load();
      _machines = result.machines;
      catalogSource = result.source;
      catalogError = result.warning;
      _machinesLoaded = true;
    } on MachineCatalogException catch (error) {
      catalogError = error.message;
      _machinesLoaded = true;
    } finally {
      machinesLoading = false;
      notifyListeners();
    }
  }

  PixabayImage? imageForMachine(String machineId) {
    if (images.isEmpty) return null;
    final index = _machines.indexWhere((machine) => machine.id == machineId);
    if (index < 0) return null;
    return images[index % images.length];
  }

  Future<void> loadImages({bool retry = false}) async {
    if (imagesLoading || (_imagesLoaded && !retry)) return;
    imagesLoading = true;
    imagesError = null;
    notifyListeners();
    try {
      final service = _imageService;
      if (service == null) {
        throw const PixabayConfigurationException(
          'La búsqueda de Pixabay no está configurada.',
        );
      }
      final result = await service.searchHeavyMachinery();
      images = result.images;
      imagesError = result.warning;
      _imagesLoaded = true;
    } on PixabayConfigurationException catch (error) {
      imagesError = error.message;
      _imagesLoaded = true;
    } on PixabayApiException catch (error) {
      imagesError = error.message;
    } on PixabayNetworkException catch (error) {
      imagesError = error.message;
    } finally {
      imagesLoading = false;
      notifyListeners();
    }
  }

  void setQuery(String v) {
    _query = v;
    notifyListeners();
  }

  void setBrand(String v) {
    _brand = v;
    notifyListeners();
  }

  void selectTask(String id) {
    _taskId = id;
    notifyListeners();
  }
}
