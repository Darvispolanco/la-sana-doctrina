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

class ContentUpdateService {
  ContentUpdateService._();

  static const String _manifestUrl =
      'https://darvispolanco.github.io/la-sana-doctrina/content/manifest.json';
  static const String _contentBase =
      'https://darvispolanco.github.io/la-sana-doctrina/content/';
  static const int _maxFileBytes = 12 * 1024 * 1024;

  static Future<Map<String, dynamic>>? _manifestFuture;
  static final Set<String> _refreshing = <String>{};

  static bool isAllowedContentPath(String path) {
    return path == 'biblia/rv1909.json' ||
        RegExp(
          r'^exegesis/(passage_commentaries|branch_unique_merged_0[12]|supplemental_commentaries)\.json    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
,
        ).hasMatch(path) ||
        RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
)
            .hasMatch(path) ||
        RegExp(r'^estudios/[0-9]{2,3}\.json    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
).hasMatch(path) ||
        RegExp(r'^evaluaciones/[a-z0-9_]+\.json    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
).hasMatch(path) ||
        path == 'diccionario/terminos.json' ||
        path == 'config/donations.json' ||
        RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
)
            .hasMatch(path);
  }

  static String? fallbackAssetPath(String path) {
    if (path == 'config/donations.json') return 'assets/content/donations.json';
    if (path == 'biblia/rv1909.json') return 'assets/bible/rv1909.json';
    if (RegExp(
      r'^exegesis/(passage_commentaries|branch_unique_merged_0[12]|supplemental_commentaries)\.json    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
,
    ).hasMatch(path)) {
      return 'assets/$path';
    }
    if (RegExp(r'^defensa/[A-Za-z0-9_-][A-Za-z0-9_.-]*\.md$')
        .hasMatch(path)) {
      return 'assets/defensa_doctrinal/' +
          path.substring('defensa/'.length);
    }
    if (RegExp(r'^perfil/(perfil-la-sana-doctrina|la-sana-doctrina-portada)\.png$')
        .hasMatch(path)) {
      return 'assets/content/perfil/' + path.substring('perfil/'.length);
    }
    if (isAllowedContentPath(path)) return 'assets/content/' + path;
    return null;
  }

  static File _cachedFile(Directory directory, String path) =>
      File(directory.path + '/' + path.replaceAll('/', '_'));

  static Future<String> loadText(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de texto no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsString();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }
    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<String> loadTextLatest(
    String path, {
    required String fallbackAssetPath,
  }) => loadText(path, fallbackAssetPath: fallbackAssetPath);

  static Future<Uint8List> loadBytes(
    String path, {
    required String fallbackAssetPath,
  }) async {
    if (!isAllowedContentPath(path) || !path.startsWith('perfil/')) {
      throw ArgumentError.value(path, 'path', 'Ruta de imagen no permitida.');
    }

    try {
      final directory = await getApplicationSupportDirectory();
      final cache = Directory(directory.path + '/content_updates');
      final file = _cachedFile(cache, path);
      if (await file.exists()) {
        unawaited(_refreshInBackground(path, file, cache));
        return await file.readAsBytes();
      }
      unawaited(_refreshInBackground(path, file, cache));
    } catch (_) {
      // Se utiliza el recurso incluido en la APK.
    }

    final data = await rootBundle.load(fallbackAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  static Future<List<ContentUpdateItem>> checkAvailableUpdates({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) _manifestFuture = null;

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
    await cache.create(recursive: true);
    final manifest = await (_manifestFuture ??= _fetchManifest(cache));
    final files = manifest['files'];
    if (files is! Map<String, dynamic>) {
      throw const FormatException('El manifiesto no es válido.');
    }

    final pending = <ContentUpdateItem>[];
    for (final entry in files.entries) {
      final path = entry.key;
      if (!isAllowedContentPath(path)) continue;
      final metadata = entry.value;
      if (metadata is! Map<String, dynamic>) continue;

      final hash = (metadata['sha256'] as String? ?? '').toLowerCase();
      final size = metadata['size'];
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        continue;
      }

      final file = _cachedFile(cache, path);
      var localHash = '';
      if (await file.exists()) {
        localHash = (await sha256.bind(file.openRead()).first).toString();
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            localHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
          } catch (_) {
            // Una entrada que no está en la APK es una actualización nueva.
          }
        }
      }

      if (localHash != hash) {
        pending.add(ContentUpdateItem(
          path: path,
          id: metadata['id'] as String? ?? path,
          sha256: hash,
          size: size,
          category: metadata['category'] as String? ?? path.split('/').first,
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
      final result = (order[a.category] ?? 99).compareTo(order[b.category] ?? 99);
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return pending;
  }

  static Future<void> downloadUpdate(ContentUpdateItem item) async {
    if (!isAllowedContentPath(item.path) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) ||
        item.size <= 0 ||
        item.size > _maxFileBytes) {
      throw const FormatException('La actualización solicitada no es válida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cache = Directory(directory.path + '/content_updates');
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

  static Future<void> _refreshInBackground(
    String path,
    File file,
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
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
          size is! int ||
          size <= 0 ||
          size > _maxFileBytes) {
        return;
      }

      if (await file.exists()) {
        final cachedHash = (await sha256.bind(file.openRead()).first).toString();
        if (cachedHash == hash) return;
      } else {
        final asset = fallbackAssetPath(path);
        if (asset != null) {
          try {
            final data = await rootBundle.load(asset);
            final bundledHash = sha256
                .convert(data.buffer.asUint8List(
                  data.offsetInBytes,
                  data.lengthInBytes,
                ))
                .toString();
            if (bundledHash == hash) return;
          } catch (_) {
            // Se descarga la entrada nueva cuando no hay respaldo empaquetado.
          }
        }
      }

      await _downloadAndVerify(path, file, hash, size);
    } catch (_) {
      // La sincronización automática no interrumpe la lectura actual.
    } finally {
      _refreshing.remove(path);
    }
  }

  static Future<void> _downloadAndVerify(
    String path,
    File file,
    String expectedHash,
    int expectedSize,
  ) async {
    if (!isAllowedContentPath(path)) {
      throw const FormatException('Ruta de contenido no permitida.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(Uri.parse(_contentBase + path));
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync')
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Contenido HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > _maxFileBytes) {
            throw const FormatException('Archivo demasiado grande.');
          }
          return buffer..addAll(chunk);
        },
      );
      if (bytes.length != expectedSize ||
          sha256.convert(bytes).toString() != expectedHash) {
        throw const FormatException(
          'El archivo no coincide con el tamaño y SHA-256 publicados.',
        );
      }

      await file.parent.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) {
        final backup = File(file.path + '.bak');
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
          await backup.delete();
        } catch (_) {
          if (!await file.exists() && await backup.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<Map<String, dynamic>> _fetchManifest(
    Directory cache,
  ) async {
    final file = File(cache.path + '/manifest.json');
    Map<String, dynamic>? local;

    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic> &&
            decoded['schemaVersion'] is int &&
            decoded['schemaVersion'] >= 1 &&
            decoded['files'] is Map<String, dynamic>) {
          local = decoded;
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
        throw HttpException('Manifiesto HTTP ' + response.statusCode.toString());
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) {
          if (buffer.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Manifiesto demasiado grande.');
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

      await cache.create(recursive: true);
      final temporary = File(file.path + '.tmp');
      await temporary.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
      return decoded;
    } catch (_) {
      _manifestFuture = null;
      return local ??
          <String, dynamic>{
            'schemaVersion': 2,
            'files': <String, dynamic>{},
          };
    } finally {
      client.close(force: true);
    }
  }
}
