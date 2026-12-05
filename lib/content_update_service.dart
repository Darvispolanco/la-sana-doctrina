import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

/// Sincronización incremental con validación criptográfica y respaldo offline.
class ContentUpdateService {
  ContentUpdateService._();

  static const _manifestUrl =
      'https://darvispolanco.github.io/la-sana-doctrina/content/manifest.json';
  static const _contentBase =
      'https://darvispolanco.github.io/la-sana-doctrina/content/';
  static const _maxFileBytes = 2 * 1024 * 1024;

  static Future<Map<String, dynamic>>? _manifestFuture;
  static final Set<String> _refreshing = <String>{};

  static bool isAllowedContentPath(String path) {
    return RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
            .hasMatch(path) ||
        RegExp(r'^estudios/[0-9]{2,3}\.json$').hasMatch(path) ||
        RegExp(r'^evaluaciones/[a-z0-9_]+\.json$').hasMatch(path) ||
        path == 'diccionario/terminos.json' ||
        RegExp(r'^perfil/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.svg$')
            .hasMatch(path);
  }

  static String? fallbackAssetPath(String relativePath) {
    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(relativePath)) {
      return 'assets/defensa_doctrinal/' +
          relativePath.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.svg$')
        .hasMatch(relativePath)) {
      return 'assets/brand/' + relativePath.substring('perfil/'.length);
    }
    if (isAllowedContentPath(relativePath)) {
      return 'assets/content/' + relativePath;
    }
    return null;
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Ruta de contenido no permitida.',
      );
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cacheDirectory, relativePath);
      if (await cachedFile.exists()) {
        unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
        return await cachedFile.readAsString();
      }
      unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
    } catch (_) {
      // La copia empaquetada mantiene la lectura disponible offline.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;
    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto de contenido no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      if (!isAllowedContentPath(entry.key)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final expectedHash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final path = entry.key;
      final cachedFile = _cachedFile(cacheDirectory, path);
      var currentHash = '';
      if (await cachedFile.exists()) {
        currentHash = (await sha256.bind(cachedFile.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final bundled = await rootBundle.load(asset);
            currentHash = sha256.convert(
              bundled.buffer.asUint8List(
                bundled.offsetInBytes,
                bundled.lengthInBytes,
              ),
            ).toString();
          } catch (_) {
            // Si el asset no existe en esta versión, la entrada es una novedad.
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
    const categoryOrder = <String, int>{
      'estudios': 0,
      'defensa': 1,
      'evaluaciones': 2,
      'diccionario': 3,
      'perfil': 4,
    };
    pending.sort((a, b) {
      final orderA = categoryOrder[a.category] ?? 99;
      final orderB = categoryOrder[b.category] ?? 99;
      final order = orderA.compareTo(orderB);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return pending;
  }

  static String _categoryFor(String path) => path.split('/').first;

  static File _cachedFile(Directory directory, String relativePath) =>
      File('${directory.path}/${relativePath.replaceAll('/', '_')}');

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    final metadata = files is Map<String, dynamic> ? files[item.path] : null;
    if (metadata is! Map<String, dynamic> ||
        metadata['sha256'] != item.sha256 ||
        metadata['size'] != item.size) {
      throw const FormatException(
        'El manifiesto cambió. Comprueba las actualizaciones otra vez.',
      );
    }

    await _downloadAndVerify(item.path, _cachedFile(cacheDirectory, item.path),
        item.sha256, item.size);
  }

  static Future<void> _refreshFileInBackground(
    String path,
    File cachedFile,
    Directory cacheDirectory,
  ) async {
    if (!_refreshing.add(path)) return;
    try {
      final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
      final files = manifest['files'];
      final metadata = files is Map<String, dynamic> ? files[path] : null;
      if (metadata is! Map<String, dynamic>) return;
      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}
    } catch (_) {
      // El refresco silencioso no puede interrumpir la lectura actual.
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
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse('$_contentBase$path'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo de contenido demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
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
    Directory cacheDirectory,
  ) async {
    final cachedManifest = File('${cacheDirectory.path}/manifest.json');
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
      final response =
          await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Manifiesto HTTP ${response.statusCode}');
      }
      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('El manifiesto supera el tamaño permitido.');
          }
          return buffer..addAll(chunk);
        },
      );
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schemaVersion'] is! int ||
          decoded['schemaVersion'] < 1 ||
          decoded['files'] is! Map<String, dynamic>) {
        throw const FormatException('Formato de manifiesto no compatible.');
      }

      await cacheDirectory.create(recursive: true);
      final temporary = File('${cachedManifest.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedManifest.exists()) await cachedManifest.delete();
      await temporary.rename(cachedManifest.path);
      return decoded;
    } catch (_) {
      // Si falla Internet se conserva la última versión conocida y se reintenta
      // en la siguiente comprobación; nunca se fija un manifiesto vacío en memoria.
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

  static String? fallbackAssetPath(String relativePath) {
    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(relativePath)) {
      return 'assets/defensa_doctrinal/${relativePath.substring('defensa/'.length)}';
    }
    if (isAllowedContentPath(relativePath)) {
      return 'assets/content/$relativePath';
    }
    return null;
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Ruta de contenido no permitida.',
      );
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cacheDirectory, relativePath);
      if (await cachedFile.exists()) {
        unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
        return await cachedFile.readAsString();
      }
      unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
    } catch (_) {
      // La copia empaquetada mantiene la lectura disponible offline.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;
    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto de contenido no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      if (!isAllowedContentPath(entry.key)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final expectedHash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final path = entry.key;
      final cachedFile = _cachedFile(cacheDirectory, path);
      var currentHash = '';
      if (await cachedFile.exists()) {
        currentHash = (await sha256.bind(cachedFile.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final bundled = await rootBundle.load(asset);
            currentHash = sha256.convert(
              bundled.buffer.asUint8List(
                bundled.offsetInBytes,
                bundled.lengthInBytes,
              ),
            ).toString();
          } catch (_) {
            // Si el asset no existe en esta versión, la entrada es una novedad.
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
    const categoryOrder = <String, int>{
      'estudios': 0,
      'defensa': 1,
      'evaluaciones': 2,
      'diccionario': 3,
      'perfil': 4,
    };
    pending.sort((a, b) {
      final orderA = categoryOrder[a.category] ?? 99;
      final orderB = categoryOrder[b.category] ?? 99;
      final order = orderA.compareTo(orderB);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return pending;
  }

  static String _categoryFor(String path) => path.split('/').first;

  static File _cachedFile(Directory directory, String relativePath) =>
      File('${directory.path}/${relativePath.replaceAll('/', '_')}');

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    final metadata = files is Map<String, dynamic> ? files[item.path] : null;
    if (metadata is! Map<String, dynamic> ||
        metadata['sha256'] != item.sha256 ||
        metadata['size'] != item.size) {
      throw const FormatException(
        'El manifiesto cambió. Comprueba las actualizaciones otra vez.',
      );
    }

    await _downloadAndVerify(item.path, _cachedFile(cacheDirectory, item.path),
        item.sha256, item.size);
  }

  static Future<void> _refreshFileInBackground(
    String path,
    File cachedFile,
    Directory cacheDirectory,
  ) async {
    if (!_refreshing.add(path)) return;
    try {
      final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
      final files = manifest['files'];
      final metadata = files is Map<String, dynamic> ? files[path] : null;
      if (metadata is! Map<String, dynamic>) return;
      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}
    } catch (_) {
      // El refresco silencioso no puede interrumpir la lectura actual.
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
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse('$_contentBase$path'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo de contenido demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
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
    Directory cacheDirectory,
  ) async {
    final cachedManifest = File('${cacheDirectory.path}/manifest.json');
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
      final response =
          await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Manifiesto HTTP ${response.statusCode}');
      }
      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('El manifiesto supera el tamaño permitido.');
          }
          return buffer..addAll(chunk);
        },
      );
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schemaVersion'] is! int ||
          decoded['schemaVersion'] < 1 ||
          decoded['files'] is! Map<String, dynamic>) {
        throw const FormatException('Formato de manifiesto no compatible.');
      }

      await cacheDirectory.create(recursive: true);
      final temporary = File('${cachedManifest.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedManifest.exists()) await cachedManifest.delete();
      await temporary.rename(cachedManifest.path);
      return decoded;
    } catch (_) {
      // Si falla Internet se conserva la última versión conocida y se reintenta
      // en la siguiente comprobación; nunca se fija un manifiesto vacío en memoria.
      _manifestFuture = null;
      return localManifest ??
          <String, dynamic>{'schemaVersion': 2, 'files': <String, dynamic>{}};
    } finally {
      client.close(force: true);
    }
  }
}
)
        .hasMatch(relativePath)) {
      return 'assets/brand/${relativePath.substring('perfil/'.length)}';
    }
    if (isAllowedContentPath(relativePath)) {
      return 'assets/content/$relativePath';
    }
    return null;
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Ruta de contenido no permitida.',
      );
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cacheDirectory, relativePath);
      if (await cachedFile.exists()) {
        unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
        return await cachedFile.readAsString();
      }
      unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
    } catch (_) {
      // La copia empaquetada mantiene la lectura disponible offline.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;
    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto de contenido no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      if (!isAllowedContentPath(entry.key)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final expectedHash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final path = entry.key;
      final cachedFile = _cachedFile(cacheDirectory, path);
      var currentHash = '';
      if (await cachedFile.exists()) {
        currentHash = (await sha256.bind(cachedFile.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final bundled = await rootBundle.load(asset);
            currentHash = sha256.convert(
              bundled.buffer.asUint8List(
                bundled.offsetInBytes,
                bundled.lengthInBytes,
              ),
            ).toString();
          } catch (_) {
            // Si el asset no existe en esta versión, la entrada es una novedad.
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
    const categoryOrder = <String, int>{
      'estudios': 0,
      'defensa': 1,
      'evaluaciones': 2,
      'diccionario': 3,
      'perfil': 4,
    };
    pending.sort((a, b) {
      final orderA = categoryOrder[a.category] ?? 99;
      final orderB = categoryOrder[b.category] ?? 99;
      final order = orderA.compareTo(orderB);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return pending;
  }

  static String _categoryFor(String path) => path.split('/').first;

  static File _cachedFile(Directory directory, String relativePath) =>
      File('${directory.path}/${relativePath.replaceAll('/', '_')}');

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    final metadata = files is Map<String, dynamic> ? files[item.path] : null;
    if (metadata is! Map<String, dynamic> ||
        metadata['sha256'] != item.sha256 ||
        metadata['size'] != item.size) {
      throw const FormatException(
        'El manifiesto cambió. Comprueba las actualizaciones otra vez.',
      );
    }

    await _downloadAndVerify(item.path, _cachedFile(cacheDirectory, item.path),
        item.sha256, item.size);
  }

  static Future<void> _refreshFileInBackground(
    String path,
    File cachedFile,
    Directory cacheDirectory,
  ) async {
    if (!_refreshing.add(path)) return;
    try {
      final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
      final files = manifest['files'];
      final metadata = files is Map<String, dynamic> ? files[path] : null;
      if (metadata is! Map<String, dynamic>) return;
      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}
    } catch (_) {
      // El refresco silencioso no puede interrumpir la lectura actual.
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
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse('$_contentBase$path'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo de contenido demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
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
    Directory cacheDirectory,
  ) async {
    final cachedManifest = File('${cacheDirectory.path}/manifest.json');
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
      final response =
          await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Manifiesto HTTP ${response.statusCode}');
      }
      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('El manifiesto supera el tamaño permitido.');
          }
          return buffer..addAll(chunk);
        },
      );
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schemaVersion'] is! int ||
          decoded['schemaVersion'] < 1 ||
          decoded['files'] is! Map<String, dynamic>) {
        throw const FormatException('Formato de manifiesto no compatible.');
      }

      await cacheDirectory.create(recursive: true);
      final temporary = File('${cachedManifest.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedManifest.exists()) await cachedManifest.delete();
      await temporary.rename(cachedManifest.path);
      return decoded;
    } catch (_) {
      // Si falla Internet se conserva la última versión conocida y se reintenta
      // en la siguiente comprobación; nunca se fija un manifiesto vacío en memoria.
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

  static String? fallbackAssetPath(String relativePath) {
    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(relativePath)) {
      return 'assets/defensa_doctrinal/${relativePath.substring('defensa/'.length)}';
    }
    if (isAllowedContentPath(relativePath)) {
      return 'assets/content/$relativePath';
    }
    return null;
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Ruta de contenido no permitida.',
      );
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/content_updates');
      final cachedFile = _cachedFile(cacheDirectory, relativePath);
      if (await cachedFile.exists()) {
        unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
        return await cachedFile.readAsString();
      }
      unawaited(_refreshFileInBackground(relativePath, cachedFile, cacheDirectory));
    } catch (_) {
      // La copia empaquetada mantiene la lectura disponible offline.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;
    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto de contenido no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      if (!isAllowedContentPath(entry.key)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final expectedHash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final path = entry.key;
      final cachedFile = _cachedFile(cacheDirectory, path);
      var currentHash = '';
      if (await cachedFile.exists()) {
        currentHash = (await sha256.bind(cachedFile.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final bundled = await rootBundle.load(asset);
            currentHash = sha256.convert(
              bundled.buffer.asUint8List(
                bundled.offsetInBytes,
                bundled.lengthInBytes,
              ),
            ).toString();
          } catch (_) {
            // Si el asset no existe en esta versión, la entrada es una novedad.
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
    const categoryOrder = <String, int>{
      'estudios': 0,
      'defensa': 1,
      'evaluaciones': 2,
      'diccionario': 3,
      'perfil': 4,
    };
    pending.sort((a, b) {
      final orderA = categoryOrder[a.category] ?? 99;
      final orderB = categoryOrder[b.category] ?? 99;
      final order = orderA.compareTo(orderB);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return pending;
  }

  static String _categoryFor(String path) => path.split('/').first;

  static File _cachedFile(Directory directory, String relativePath) =>
      File('${directory.path}/${relativePath.replaceAll('/', '_')}');

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
    final files = manifest['files'];
    final metadata = files is Map<String, dynamic> ? files[item.path] : null;
    if (metadata is! Map<String, dynamic> ||
        metadata['sha256'] != item.sha256 ||
        metadata['size'] != item.size) {
      throw const FormatException(
        'El manifiesto cambió. Comprueba las actualizaciones otra vez.',
      );
    }

    await _downloadAndVerify(item.path, _cachedFile(cacheDirectory, item.path),
        item.sha256, item.size);
  }

  static Future<void> _refreshFileInBackground(
    String path,
    File cachedFile,
    Directory cacheDirectory,
  ) async {
    if (!_refreshing.add(path)) return;
    try {
      final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
      final files = manifest['files'];
      final metadata = files is Map<String, dynamic> ? files[path] : null;
      if (metadata is! Map<String, dynamic>) return;
      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}
    } catch (_) {
      // El refresco silencioso no puede interrumpir la lectura actual.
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
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse('$_contentBase$path'));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ${response.statusCode}');
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo de contenido demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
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
    Directory cacheDirectory,
  ) async {
    final cachedManifest = File('${cacheDirectory.path}/manifest.json');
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
      final response =
          await request.close().timeout(const Duration(seconds: 18));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Manifiesto HTTP ${response.statusCode}');
      }
      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('El manifiesto supera el tamaño permitido.');
          }
          return buffer..addAll(chunk);
        },
      );
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schemaVersion'] is! int ||
          decoded['schemaVersion'] < 1 ||
          decoded['files'] is! Map<String, dynamic>) {
        throw const FormatException('Formato de manifiesto no compatible.');
      }

      await cacheDirectory.create(recursive: true);
      final temporary = File('${cachedManifest.path}.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await cachedManifest.exists()) await cachedManifest.delete();
      await temporary.rename(cachedManifest.path);
      return decoded;
    } catch (_) {
      // Si falla Internet se conserva la última versión conocida y se reintenta
      // en la siguiente comprobación; nunca se fija un manifiesto vacío en memoria.
      _manifestFuture = null;
      return localManifest ??
          <String, dynamic>{'schemaVersion': 2, 'files': <String, dynamic>{}};
    } finally {
      client.close(force: true);
    }
  }
}
