import 'package:flutter/foundation.dart';
import '../models/machine.dart';
import '../services/pixabay_service.dart';

class CatalogVM extends ChangeNotifier {
  final PixabayService? _imageService;

  CatalogVM({PixabayService? imageService}) : _imageService = imageService;

  String _query = '';
  String _brand = 'Todos';
  String? _taskId;
  List<PixabayImage> images = const [];
  bool imagesLoading = false;
  bool _imagesLoaded = false;
  String? imagesError;

  String get brand => _brand;
  String? get taskId => _taskId;
  final brands = const ['Todos', 'CAT', 'Bobcat', 'Genie'];

  List<Machine> get filtered {
    final q = _query.toLowerCase();
    return kMachines
        .where((m) =>
            (_brand == 'Todos' || m.brand == _brand) &&
            (m.name.toLowerCase().contains(q) ||
                m.brand.toLowerCase().contains(q)))
        .toList();
  }

  JobTask? get task =>
      _taskId == null ? null : kTasks.firstWhere((t) => t.id == _taskId);
  Machine? get recommended =>
      task == null ? null : machineById(task!.machineId);

  PixabayImage? imageForMachine(String machineId) {
    if (images.isEmpty) return null;
    final index = kMachines.indexWhere((machine) => machine.id == machineId);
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

  void setQuery(String v) { _query = v; notifyListeners(); }
  void setBrand(String v) { _brand = v; notifyListeners(); }
  void selectTask(String id) { _taskId = id; notifyListeners(); }
}
