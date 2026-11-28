import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'storage_service.dart';

class PixabayImage {
  final int id;
  final String previewUrl;
  final String imageUrl;
  final String pageUrl;
  final String user;

  const PixabayImage({
    required this.id,
    required this.previewUrl,
    required this.imageUrl,
    required this.pageUrl,
    required this.user,
  });

  Map<String, Object> toJson() => {
        'id': id,
        'previewUrl': previewUrl,
        'imageUrl': imageUrl,
        'pageUrl': pageUrl,
        'user': user,
      };

  factory PixabayImage.fromJson(Map<String, dynamic> json) => PixabayImage(
        id: json['id'] as int,
        previewUrl: json['previewUrl'] as String,
        imageUrl: json['imageUrl'] as String,
        pageUrl: json['pageUrl'] as String,
        user: json['user'] as String,
      );
}

class PixabaySearchResult {
  final List<PixabayImage> images;
  final bool fromCache;
  final String? warning;

  const PixabaySearchResult({
    required this.images,
    required this.fromCache,
    this.warning,
  });
}

class PixabayConfigurationException implements Exception {
  final String message;
  const PixabayConfigurationException(this.message);

  @override
  String toString() => message;
}

class PixabayApiException implements Exception {
  final String message;
  const PixabayApiException(this.message);

  @override
  String toString() => message;
}

class PixabayNetworkException implements Exception {
  final String message;
  const PixabayNetworkException(this.message);

  @override
  String toString() => message;
}

class PixabayService {
  static const _cacheKey = 'pixabay.heavy_machinery.images';
  static const _cacheTimeKey = 'pixabay.heavy_machinery.cached_at';
  static const _cacheDuration = Duration(hours: 24);
  static const _endpoint = 'https://pixabay.com/api/';

  final StorageService _storage;
  final http.Client _client;
  final String _apiKey;

  PixabayService({
    required StorageService storage,
    http.Client? client,
    String? apiKey,
  })  : _storage = storage,
        _client = client ?? http.Client(),
        _apiKey = apiKey ?? const String.fromEnvironment('PIXABAY_API_KEY');

  Future<PixabaySearchResult> searchHeavyMachinery() async {
    final cachedImages = _readCachedImages();
    final cachedAt = DateTime.tryParse(
      _storage.getString(_cacheTimeKey) ?? '',
    );
    final isFresh = cachedImages != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _cacheDuration;

    if (isFresh) {
      return PixabaySearchResult(images: cachedImages, fromCache: true);
    }

    if (_apiKey.trim().isEmpty) {
      if (cachedImages != null && cachedImages.isNotEmpty) {
        return PixabaySearchResult(
          images: cachedImages,
          fromCache: true,
          warning: 'Sin conexión a Pixabay; se muestran imágenes guardadas.',
        );
      }
      throw const PixabayConfigurationException(
        'Configura PIXABAY_API_KEY para cargar fotos. La búsqueda funciona como respaldo con imágenes locales.',
      );
    }

    final uri = Uri.parse(_endpoint).replace(queryParameters: {
      'key': _apiKey,
      'q': 'heavy machinery',
      'image_type': 'photo',
      'orientation': 'horizontal',
      'safesearch': 'true',
      'per_page': '24',
      'lang': 'en',
    });

    try {
      final response = await _client.get(uri).timeout(
            const Duration(seconds: 15),
          );
      if (response.statusCode != 200) {
        if (cachedImages != null && cachedImages.isNotEmpty) {
          return PixabaySearchResult(
            images: cachedImages,
            fromCache: true,
            warning: 'Pixabay respondió ${response.statusCode}; se usan imágenes guardadas.',
          );
        }
        throw PixabayApiException(
          'Pixabay respondió con el código ${response.statusCode}.',
        );
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final hits = body['hits'] as List<dynamic>? ?? const [];
      final images = hits
          .whereType<Map<String, dynamic>>()
          .map(_imageFromApi)
          .whereType<PixabayImage>()
          .toList(growable: false);

      await _storage.setString(
        _cacheKey,
        jsonEncode(images.map((image) => image.toJson()).toList()),
      );
      await _storage.setString(_cacheTimeKey, DateTime.now().toIso8601String());

      return PixabaySearchResult(images: images, fromCache: false);
    } on http.ClientException {
      return _useStaleOrThrow(cachedImages);
    } on TimeoutException {
      return _useStaleOrThrow(cachedImages);
    } on FormatException {
      if (cachedImages != null && cachedImages.isNotEmpty) {
        return PixabaySearchResult(
          images: cachedImages,
          fromCache: true,
          warning: 'No se pudo leer la respuesta de Pixabay; se usan imágenes guardadas.',
        );
      }
      throw const PixabayApiException('La respuesta de Pixabay no tiene un formato válido.');
    } on PixabayApiException {
      rethrow;
    } on PixabayNetworkException {
      rethrow;
    } on PixabayConfigurationException {
      rethrow;
    }
  }

  List<PixabayImage>? _readCachedImages() {
    final raw = _storage.getString(_cacheKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PixabayImage.fromJson)
          .toList(growable: false);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  PixabayImage? _imageFromApi(Map<String, dynamic> hit) {
    final previewUrl = hit['previewURL'];
    final imageUrl = hit['webformatURL'];
    final pageUrl = hit['pageURL'];
    final id = hit['id'];
    if (id is! int ||
        previewUrl is! String ||
        imageUrl is! String ||
        pageUrl is! String) {
      return null;
    }
    return PixabayImage(
      id: id,
      previewUrl: previewUrl,
      imageUrl: imageUrl,
      pageUrl: pageUrl,
      user: hit['user'] as String? ?? 'Pixabay contributor',
    );
  }

  PixabaySearchResult _useStaleOrThrow(List<PixabayImage>? cachedImages) {
    if (cachedImages != null && cachedImages.isNotEmpty) {
      return PixabaySearchResult(
        images: cachedImages,
        fromCache: true,
        warning: 'Sin conexión a Pixabay; se muestran imágenes guardadas.',
      );
    }
    throw const PixabayNetworkException(
      'No se pudo conectar con Pixabay. Revisa tu conexión a internet.',
    );
  }
}
