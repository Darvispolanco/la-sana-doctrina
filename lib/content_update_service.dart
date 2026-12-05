import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class ContentUpdateItem {
  const ContentUpdateItem({
    required this.path,
    required this.id,
    required this.sha256,
    required this.size,
    required this.category,
    required this.title,
    required this.description,
  });

  final String path;
  final String id;
  final String sha256;
  final int size;
  final String category;
  final String title;
  final String description;
}

/// Descarga contenido incremental y conserva una copia local para uso offline.
class ContentUpdateService {
  ContentUpdateService._();

  static const String _manifestUrl =
      'https://darvispolanco.github.io/la-sana-doctrina/content/manifest.json';
  static const String _contentBase =
      'https://darvispolanco.github.io/la-sana-doctrina/content/';
  static const int _maxFileBytes = 2 * 1024 * 1024;
  static const int _maxManifestBytes = 1024 * 1024;

  static Future<Map<String, dynamic>>? _manifestFuture;
  static final Set<String> _refreshing = <String>{};

  static bool isAllowedContentPath(String path) {
    return RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
            .hasMatch(path) ||
        RegExp(r'^estudios/[0-9]{2,3}\.json$').hasMatch(path) ||
        RegExp(r'^evaluaciones/[a-z0-9_]+\.json$').hasMatch(path) ||
        path == 'diccionario/terminos.json' ||
        RegExp(r'^perfil/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.png
            .hasMatch(path);
  }

  static String? fallbackAssetPath(String path) {
    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/${path.substring('defensa/'.length)}';
    }
    if (RegExp(r'^perfil/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.svg$')
        .hasMatch(path)) {
      return 'assets/brand/${path.substring('perfil/'.length)}';
    }
    if (isAllowedContentPath(path)) return 'assets/content/$path';
    return null;
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath)) {
      throw ArgumentError.value(relativePath, 'relativePath', 'Ruta no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cache, relativePath);
      if (await cachedFile.exists()) {
        unawaited(_refreshFileInBackground(relativePath, cachedFile, cache));
        return await cachedFile.readAsString();
      }
      unawaited(_refreshFileInBackground(relativePath, cachedFile, cache));
    } catch (_) {
      // Si el almacenamiento no está disponible, se utiliza el asset local.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<Uint8List> loadBytes(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath) ||
        !relativePath.startsWith('perfil/')) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Ruta de imagen no permitida.',
      );
    }
    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cacheDirectory, relativePath);
      if (await cachedFile.exists()) {
        unawaited(
          _refreshFileInBackground(relativePath, cachedFile, cacheDirectory),
        );
        return cachedFile.readAsBytes();
      }
      unawaited(
        _refreshFileInBackground(relativePath, cachedFile, cacheDirectory),
      );
    } catch (_) {
      // El recurso incluido en la APK sigue disponible offline.
    }
    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;
    final directory = await getApplicationSupportDirectory();
    final cache = Directory('${directory.path}/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto de contenido no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final expectedHash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!_validHash(expectedHash) || size is! int ||
          size <= 0 || size > _maxFileBytes) {
        continue;
      }

      final cachedFile = _cachedFile(cache, path);
      var currentHash = '';
      if (await cachedFile.exists()) {
        currentHash = (await sha256.bind(cachedFile.openRead()).first).toString();
      } else {
        final assetPath = fallbackAssetPath(path);
        if (assetPath != null) {
          try {
            final data = await rootBundle.load(assetPath);
            currentHash = sha256.convert(data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            )).toString();
          } catch (_) {
            // Un asset ausente se considera contenido nuevo.
          }
        }
      }

      if (currentHash != expectedHash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: expectedHash,
          size: size,
          category: metadata['category'] as String? ?? _categoryFor(path),
          title: metadata['title'] as String? ?? path,
          description: metadata['description'] as String? ?? '',
        ));
      }
    }

    const order = <String, int>{
      'estudios': 0,
      'defensa': 1,
      'evaluaciones': 2,
      'diccionario': 3,
      'perfil': 4,
    };
    pending.sort((a, b) {
      final byCategory = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return byCategory != 0 ? byCategory : a.id.compareTo(b.id);
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !_validHash(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory('${directory.path}/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    final metadata = files is Map<String, dynamic> ? files[item.path] : null;
    if (metadata is! Map<String, dynamic> ||
        metadata['sha256'] != item.sha256 ||
        metadata['size'] != item.size) {
      throw const FormatException(
        'El manifiesto cambió. Comprueba las actualizaciones otra vez.',
      );
    }
    await _downloadAndVerify(
      item.path,
      _cachedFile(cache, item.path),
      item.sha256,
      item.size,
    );
  }

  static String _categoryFor(String path) => path.split('/').first;

  static bool _validHash(String value) =>
      RegExp(r'^[a-f0-9]{64}$').hasMatch(value);

  static File _cachedFile(Directory directory, String path) =>
      File('${directory.path}/${path.replaceAll('/', '_')}');

  static Future<void> _refreshFileInBackground(
    String path,
    File cachedFile,
    Directory cache,
  ) async {
    if (!_refreshing.add(path)) return;
    try {
      final manifest = await (_manifestFuture ??= _fetchManifest(cache));
      final files = manifest['files'];
      final metadata = files is Map<String, dynamic> ? files[path] : null;
      if (metadata is! Map<String, dynamic>) return;
      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!_validHash(hash) || size is! int ||
          size <= 0 || size > _maxFileBytes) {
        return;
      }
      if (await cachedFile.exists()) {
        final current = (await sha256.bind(cachedFile.openRead()).first).toString();
        if (current == hash) return;
      }
      await _downloadAndVerify(path, cachedFile, hash, size);
    } catch (_) {
      // El refresco en segundo plano nunca interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File cachedFile,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path) || !_validHash(expectedHash) ||
        expectedSize <= 0 || expectedSize > _maxFileBytes) {
      throw const FormatException('Metadatos de contenido no válidos.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse('$_contentBase$path'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response = await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(<int>[], (buffer, chunk) {
        if (buffer.length + chunk.length > _maxFileBytes) {
          throw const FormatException('Archivo de contenido demasiado grande.');
        }
        return buffer..addAll(chunk);
      });
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo descargado no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await cachedFile.parent.create(recursive: true);
      final temporary = File('${cachedFile.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedFile.exists()) await cachedFile.delete();
      await temporary.rename(cachedFile.path);
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final cachedManifest = File('${cache.path}/manifest.json');
    Map<String, dynamic>? localManifest;
    if (await cachedManifest.exists()) {
      try {
        final decoded = jsonDecode(await cachedManifest.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          localManifest = decoded;
        }
      } catch (_) {
        // Se intentará recuperar el manifiesto remoto.
      }
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_manifestUrl));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/json')
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync');
      final response = await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Manifiesto HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(<int>[], (buffer, chunk) {
        if (buffer.length + chunk.length > _maxManifestBytes) {
          throw const FormatException('El manifiesto supera el tamaño permitido.');
        }
        return buffer..addAll(chunk);
      });
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schemaVersion'] is! int ||
          decoded['schemaVersion'] < 1 ||
          decoded['files'] is! Map<String, dynamic>) {
        throw const FormatException('Formato de manifiesto no compatible.');
      }

      await cache.create(recursive: true);
      final temporary = File('${cachedManifest.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedManifest.exists()) await cachedManifest.delete();
      await temporary.rename(cachedManifest.path);
      return decoded;
    } catch (_) {
      // No se conserva un Future fallido: la siguiente comprobación podrá reintentar.
      _manifestFuture = null;
      return localManifest ??
          <String, dynamic>{'schemaVersion': 2, 'files': <String, dynamic>{}};
    } finally {
      client.close(force: true);
    }
  }
}
)
            .hasMatch(path);
  }

  static String? fallbackAssetPath(String path) {
    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/${path.substring('defensa/'.length)}';
    }
    if (RegExp(r'^perfil/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.svg$')
        .hasMatch(path)) {
      return 'assets/brand/${path.substring('perfil/'.length)}';
    }
    if (isAllowedContentPath(path)) return 'assets/content/$path';
    return null;
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath)) {
      throw ArgumentError.value(relativePath, 'relativePath', 'Ruta no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cache, relativePath);
      if (await cachedFile.exists()) {
        unawaited(_refreshFileInBackground(relativePath, cachedFile, cache));
        return await cachedFile.readAsString();
      }
      unawaited(_refreshFileInBackground(relativePath, cachedFile, cache));
    } catch (_) {
      // Si el almacenamiento no está disponible, se utiliza el asset local.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;
    final directory = await getApplicationSupportDirectory();
    final cache = Directory('${directory.path}/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto de contenido no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final expectedHash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!_validHash(expectedHash) || size is! int ||
          size <= 0 || size > _maxFileBytes) {
        continue;
      }

      final cachedFile = _cachedFile(cache, path);
      var currentHash = '';
      if (await cachedFile.exists()) {
        currentHash = (await sha256.bind(cachedFile.openRead()).first).toString();
      } else {
        final assetPath = fallbackAssetPath(path);
        if (assetPath != null) {
          try {
            final data = await rootBundle.load(assetPath);
            currentHash = sha256.convert(data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            )).toString();
          } catch (_) {
            // Un asset ausente se considera contenido nuevo.
          }
        }
      }

      if (currentHash != expectedHash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: expectedHash,
          size: size,
          category: metadata['category'] as String? ?? _categoryFor(path),
          title: metadata['title'] as String? ?? path,
          description: metadata['description'] as String? ?? '',
        ));
      }
    }

    const order = <String, int>{
      'estudios': 0,
      'defensa': 1,
      'evaluaciones': 2,
      'diccionario': 3,
      'perfil': 4,
    };
    pending.sort((a, b) {
      final byCategory = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return byCategory != 0 ? byCategory : a.id.compareTo(b.id);
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !_validHash(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory('${directory.path}/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    final metadata = files is Map<String, dynamic> ? files[item.path] : null;
    if (metadata is! Map<String, dynamic> ||
        metadata['sha256'] != item.sha256 ||
        metadata['size'] != item.size) {
      throw const FormatException(
        'El manifiesto cambió. Comprueba las actualizaciones otra vez.',
      );
    }
    await _downloadAndVerify(
      item.path,
      _cachedFile(cache, item.path),
      item.sha256,
      item.size,
    );
  }

  static String _categoryFor(String path) => path.split('/').first;

  static bool _validHash(String value) =>
      RegExp(r'^[a-f0-9]{64}$').hasMatch(value);

  static File _cachedFile(Directory directory, String path) =>
      File('${directory.path}/${path.replaceAll('/', '_')}');

  static Future<void> _refreshFileInBackground(
    String path,
    File cachedFile,
    Directory cache,
  ) async {
    if (!_refreshing.add(path)) return;
    try {
      final manifest = await (_manifestFuture ??= _fetchManifest(cache));
      final files = manifest['files'];
      final metadata = files is Map<String, dynamic> ? files[path] : null;
      if (metadata is! Map<String, dynamic>) return;
      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!_validHash(hash) || size is! int ||
          size <= 0 || size > _maxFileBytes) {
        return;
      }
      if (await cachedFile.exists()) {
        final current = (await sha256.bind(cachedFile.openRead()).first).toString();
        if (current == hash) return;
      }
      await _downloadAndVerify(path, cachedFile, hash, size);
    } catch (_) {
      // El refresco en segundo plano nunca interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File cachedFile,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path) || !_validHash(expectedHash) ||
        expectedSize <= 0 || expectedSize > _maxFileBytes) {
      throw const FormatException('Metadatos de contenido no válidos.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse('$_contentBase$path'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response = await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(<int>[], (buffer, chunk) {
        if (buffer.length + chunk.length > _maxFileBytes) {
          throw const FormatException('Archivo de contenido demasiado grande.');
        }
        return buffer..addAll(chunk);
      });
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo descargado no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await cachedFile.parent.create(recursive: true);
      final temporary = File('${cachedFile.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedFile.exists()) await cachedFile.delete();
      await temporary.rename(cachedFile.path);
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final cachedManifest = File('${cache.path}/manifest.json');
    Map<String, dynamic>? localManifest;
    if (await cachedManifest.exists()) {
      try {
        final decoded = jsonDecode(await cachedManifest.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          localManifest = decoded;
        }
      } catch (_) {
        // Se intentará recuperar el manifiesto remoto.
      }
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_manifestUrl));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/json')
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync');
      final response = await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Manifiesto HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(<int>[], (buffer, chunk) {
        if (buffer.length + chunk.length > _maxManifestBytes) {
          throw const FormatException('El manifiesto supera el tamaño permitido.');
        }
        return buffer..addAll(chunk);
      });
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schemaVersion'] is! int ||
          decoded['schemaVersion'] < 1 ||
          decoded['files'] is! Map<String, dynamic>) {
        throw const FormatException('Formato de manifiesto no compatible.');
      }

      await cache.create(recursive: true);
      final temporary = File('${cachedManifest.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedManifest.exists()) await cachedManifest.delete();
      await temporary.rename(cachedManifest.path);
      return decoded;
    } catch (_) {
      // No se conserva un Future fallido: la siguiente comprobación podrá reintentar.
      _manifestFuture = null;
      return localManifest ??
          <String, dynamic>{'schemaVersion': 2, 'files': <String, dynamic>{}};
    } finally {
      client.close(force: true);
    }
  }
}
