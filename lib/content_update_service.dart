import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Actualiza documentos de forma incremental sin bloquear la lectura.
/// Los recursos empaquetados siguen siendo la fuente inmediata y el respaldo offline.
class ContentUpdateService {
  ContentUpdateService._();

  static const _manifestUrl =
      'https://darvispolanco.github.io/la-sana-doctrina/content/manifest.json';
  static const _contentBase =
      'https://darvispolanco.github.io/la-sana-doctrina/content/';
  static const _maxDocumentBytes = 2 * 1024 * 1024;

  static Future<Map<String, dynamic>>? _manifestFuture;
  static final Set<String> _refreshing = <String>{};

  static Future<String> loadText(
    String relativePath, {
    required String fallbackAssetPath,
  }) async {
    if (!RegExp(r'^defensa/[a-zA-Z0-9_.-]+\.md$').hasMatch(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Ruta de contenido no permitida.',
      );
    }

    // Nunca se bloquea la apertura de Defensa esperando Internet o plugins.
    // En pruebas/widget tests, si path_provider no está disponible, se usa el asset.
    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/content_updates');
      final cachedFile = File(
        '${cacheDirectory.path}/${relativePath.replaceAll('/', '_')}',
      );

      if (await cachedFile.exists()) {
        unawaited(_refreshFile(relativePath, cachedFile, cacheDirectory));
        return cachedFile.readAsString();
      }

      unawaited(_refreshFile(relativePath, cachedFile, cacheDirectory));
    } catch (_) {
      // Entornos sin almacenamiento/plugin y dispositivos sin acceso conservan assets.
    }

    return rootBundle.loadString(fallbackAssetPath);
  }

  static Future<void> _refreshFile(
    String relativePath,
    File cachedFile,
    Directory cacheDirectory,
  ) async {
    if (!_refreshing.add(relativePath)) return;
    try {
      await cacheDirectory.create(recursive: true);
      final manifest = await (_manifestFuture ??= _fetchManifest(cacheDirectory));
      final files = manifest['files'] as Map<String, dynamic>;
      final entry = files[relativePath];
      if (entry is! Map<String, dynamic>) return;

      final expectedHash = (entry['sha256'] as String? ?? '').toLowerCase();
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) return;

      if (await cachedFile.exists()) {
        final localHash = await sha256.bind(cachedFile.openRead()).first;
        if (localHash.toString() == expectedHash) return;
      }

      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 12);
      try {
        final uri = Uri.parse('$_contentBase$relativePath');
        final request = await client.getUrl(uri);
        request.headers.set(
          HttpHeaders.userAgentHeader,
          'LaSanaDoctrina-Content-Sync',
        );
        final response =
            await request.close().timeout(const Duration(seconds: 20));
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('Contenido HTTP ${response.statusCode}');
        }

        final bytes = await response.fold<List<int>>(
          <int>[],
          (buffer, chunk) {
            if (buffer.length + chunk.length > _maxDocumentBytes) {
              throw const FormatException(
                'Documento de contenido demasiado grande.',
              );
            }
            return buffer..addAll(chunk);
          },
        );

        if (sha256.convert(bytes).toString() != expectedHash) {
          throw const FormatException(
            'El documento no coincide con el SHA-256 publicado.',
          );
        }

        // Escritura atómica: la copia anterior permanece intacta hasta validar.
        final temporary = File('${cachedFile.path}.tmp');
        await temporary.writeAsBytes(bytes, flush: true);
        if (await cachedFile.exists()) await cachedFile.delete();
        await temporary.rename(cachedFile.path);
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      // Una caída de red nunca afecta la versión visible ni el respaldo incluido.
    } finally {
      _refreshing.remove(relativePath);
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
            decoded['schemaVersion'] == 1 &&
            decoded['files'] is Map<String, dynamic>) {
          localManifest = decoded;
        }
      } catch (_) {
        // Se intenta obtener el manifiesto publicado.
      }
    }

    try {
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
          throw HttpException('Manifest HTTP ${response.statusCode}');
        }
        final bytes = await response.fold<List<int>>(
          <int>[],
          (buffer, chunk) {
            if (buffer.length + chunk.length > 1024 * 1024) {
              throw const FormatException(
                'El manifiesto supera el tamaño permitido.',
              );
            }
            return buffer..addAll(chunk);
          },
        );
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is! Map<String, dynamic> ||
            decoded['schemaVersion'] != 1 ||
            decoded['files'] is! Map<String, dynamic>) {
          throw const FormatException(
            'Formato de manifiesto no compatible.',
          );
        }

        final temporary = File('${cachedManifest.path}.tmp');
        await temporary.writeAsBytes(bytes, flush: true);
        if (await cachedManifest.exists()) await cachedManifest.delete();
        await temporary.rename(cachedManifest.path);
        return decoded;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return localManifest ??
          <String, dynamic>{
            'schemaVersion': 1,
            'files': <String, dynamic>{},
          };
    }
  }
}
