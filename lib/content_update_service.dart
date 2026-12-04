import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// Sincroniza documentos de contenido individualmente.
/// La copia incluida en la APK sigue siendo el respaldo offline.
class ContentUpdateService {
  ContentUpdateService._();

  static const _manifestUrl =
      'https://darvispolanco.github.io/la-sana-doctrina/content/manifest.json';
  static const _contentBase =
      'https://darvispolanco.github.io/la-sana-doctrina/content/';
  static const _maxDocumentBytes = 2 * 1024 * 1024;

  static Future<Map<String, dynamic>>? _manifestFuture;

  static Future<Map<String, dynamic>> _loadManifest() =>
      _manifestFuture ??= _fetchManifest();

  static Future<Map<String, dynamic>> _fetchManifest() async {
    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final cachedManifest = File('${cacheDirectory.path}/manifest.json');

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      try {
        final request = await client.getUrl(Uri.parse(_manifestUrl));
        request.headers
          ..set(HttpHeaders.acceptHeader, 'application/json')
          ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync');
        final response = await request.close().timeout(const Duration(seconds: 18));
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('Manifest HTTP ${response.statusCode}');
        }
        final bytes = await response.fold<List<int>>(
          <int>[],
          (buffer, chunk) => buffer..addAll(chunk),
        );
        if (bytes.length > 1024 * 1024) {
          throw const FormatException('El manifiesto supera el tamaño permitido.');
        }
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is! Map<String, dynamic> ||
            decoded['schemaVersion'] != 1 ||
            decoded['files'] is! Map<String, dynamic>) {
          throw const FormatException('Formato de manifiesto no compatible.');
        }
        final temporary = File('${cachedManifest.path}.tmp');
        await temporary.writeAsBytes(bytes, flush: true);
        await temporary.rename(cachedManifest.path);
        return decoded;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      if (await cachedManifest.exists()) {
        try {
          final decoded = jsonDecode(await cachedManifest.readAsString());
          if (decoded is Map<String, dynamic> &&
              decoded['schemaVersion'] == 1 &&
              decoded['files'] is Map<String, dynamic>) {
            return decoded;
          }
        } catch (_) {
          // Se conserva el respaldo empaquetado si el manifiesto local no sirve.
        }
      }
      return <String, dynamic>{'schemaVersion': 1, 'files': <String, dynamic>{}};
    }
  }

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!RegExp(r'^defensa/[a-zA-Z0-9_.-]+\.md$').hasMatch(relativePath)) {
      throw ArgumentError.value(relativePath, 'relativePath', 'Ruta de contenido no permitida.');
    }

    final directory = await getApplicationSupportDirectory();
    final cacheDirectory = Directory('${directory.path}/content_updates');
    await cacheDirectory.create(recursive: true);
    final cachedFile = File('${cacheDirectory.path}/${relativePath.replaceAll('/', '_')}');

    final manifest = await _loadManifest();
    final files = manifest['files'] as Map<String, dynamic>;
    final entry = files[relativePath];
    final expectedHash = entry is Map<String, dynamic>
        ? (entry['sha256'] as String? ?? '').toLowerCase()
        : '';
    final validExpectedHash = RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash);

    if (await cachedFile.exists()) {
      final cachedHash = await sha256.bind(cachedFile.openRead()).first;
      if (!validExpectedHash || cachedHash.toString() == expectedHash) {
        return cachedFile.readAsString();
      }
    }

    if (validExpectedHash) {
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
        try {
          final uri = Uri.parse('$_contentBase$relativePath');
          final request = await client.getUrl(uri);
          request.headers.set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-Content-Sync');
          final response = await request.close().timeout(const Duration(seconds: 20));
          if (response.statusCode != HttpStatus.ok) {
            throw HttpException('Contenido HTTP ${response.statusCode}');
          }
          final bytes = await response.fold<List<int>>(
            <int>[],
            (buffer, chunk) {
              if (buffer.length + chunk.length > _maxDocumentBytes) {
                throw const FormatException('Documento de contenido demasiado grande.');
              }
              return buffer..addAll(chunk);
            },
          );
          final actualHash = sha256.convert(bytes).toString();
          if (actualHash != expectedHash) {
            throw const FormatException('El documento no coincide con el SHA-256 publicado.');
          }
          final text = utf8.decode(bytes);
          final temporary = File('${cachedFile.path}.tmp');
          await temporary.writeAsBytes(bytes, flush: true);
          await temporary.rename(cachedFile.path);
          return text;
        } finally {
          client.close(force: true);
        }
      } catch (_) {
        // Una actualización fallida nunca destruye la versión almacenada.
      }
    }

    if (await cachedFile.exists()) return cachedFile.readAsString();
    return File(fallbackAssetPath).exists()
        ? await cachedFile.readAsString()
        : _loadBundledAsset(fallbackAssetPath);
  }

  static Future<String> _loadBundledAsset(String assetPath) async {
    // Carga diferida para no acoplar el servicio a widgets ni repositorios.
    final data = await _rootBundleLoad(assetPath);
    return data;
  }

  static Future<String> Function(String) _rootBundleLoad = _defaultAssetLoader;

  static Future<String> _defaultAssetLoader(String assetPath) async {
    throw StateError(
      'No se configuró el lector de recursos Flutter para $assetPath.',
    );
  }

  /// Se configura desde el punto de entrada de la aplicación.
  static void configureAssetLoader(Future<String> Function(String) loader) {
    _rootBundleLoad = loader;
  }
}
