import 'dart:convert';
import 'dart:io';

import 'package:apk_sideload/install_apk.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.releaseNotes,
    required this.apkUrl,
    required this.checksumUrl,
  });

  final String version;
  final int buildNumber;
  final String releaseNotes;
  final Uri apkUrl;
  final Uri checksumUrl;
}

class AppUpdateService {
  static const _releaseApi =
      'https://api.github.com/repos/Darvispolanco/la-sana-doctrina/releases/latest';
  static const _apkAssetName = 'LaSanaDoctrina-latest.apk';
  static const _checksumAssetName = 'LaSanaDoctrina-latest.apk.sha256';
  static const _maxApkBytes = 250 * 1024 * 1024;

  static Future<AppUpdateInfo?> checkForUpdate() async {
    if (!Platform.isAndroid) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(_releaseApi));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater');
      final response = await request.close().timeout(const Duration(seconds: 20));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('GitHub respondió con código ${response.statusCode}.');
      }

      final payload = jsonDecode(await response.transform(utf8.decoder).join())
          as Map<String, dynamic>;
      final tag = (payload['tag_name'] as String? ?? '').trim();
      final match = RegExp(r'build(\\d+)', caseSensitive: false).firstMatch(tag);
      final remoteBuild = int.tryParse(match?.group(1) ?? '');
      if (remoteBuild == null) {
        throw const FormatException('La versión publicada no tiene un número de compilación válido.');
      }

      final packageInfo = await PackageInfo.fromPlatform();
      final localBuild = int.tryParse(packageInfo.buildNumber) ?? 0;
      if (remoteBuild <= localBuild) return null;

      final assets = (payload['assets'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>();
      Map<String, dynamic>? apkAsset;
      Map<String, dynamic>? checksumAsset;
      for (final asset in assets) {
        if (asset['name'] == _apkAssetName) apkAsset = asset;
        if (asset['name'] == _checksumAssetName) checksumAsset = asset;
      }
      if (apkAsset == null || checksumAsset == null) {
        throw const FormatException('La publicación no contiene el APK y su suma de verificación.');
      }

      final apkUrl = Uri.tryParse(apkAsset['browser_download_url'] as String? ?? '');
      final checksumUrl =
          Uri.tryParse(checksumAsset['browser_download_url'] as String? ?? '');
      if (apkUrl == null ||
          checksumUrl == null ||
          apkUrl.scheme != 'https' ||
          checksumUrl.scheme != 'https' ||
          apkUrl.host != 'github.com' ||
          checksumUrl.host != 'github.com') {
        throw const FormatException('Los enlaces de actualización no son válidos.');
      }

      return AppUpdateInfo(
        version: (payload['name'] as String? ?? tag).trim(),
        buildNumber: remoteBuild,
        releaseNotes: (payload['body'] as String? ?? '').trim(),
        apkUrl: apkUrl,
        checksumUrl: checksumUrl,
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<File> downloadAndVerify(
    AppUpdateInfo update, {
    required void Function(int received, int total) onProgress,
  }) async {
    final directory = await getTemporaryDirectory();
    final apkFile = File('${directory.path}/LaSanaDoctrina-update.apk');
    if (await apkFile.exists()) await apkFile.delete();

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(update.apkUrl);
      request.headers.set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater');
      final response = await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('No se pudo descargar el APK (HTTP ${response.statusCode}).');
      }
      final total = response.contentLength;
      if (total > _maxApkBytes) {
        throw const FormatException('El archivo de actualización supera el tamaño permitido.');
      }

      final sink = apkFile.openWrite();
      var received = 0;
      try {
        await for (final chunk in response) {
          received += chunk.length;
          if (received > _maxApkBytes) {
            throw const FormatException('El archivo de actualización supera el tamaño permitido.');
          }
          sink.add(chunk);
          onProgress(received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (received == 0 || (total > 0 && received != total)) {
        throw const FormatException('La descarga quedó incompleta.');
      }

      final checksumRequest = await client.getUrl(update.checksumUrl);
      checksumRequest.headers.set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater');
      final checksumResponse =
          await checksumRequest.close().timeout(const Duration(seconds: 20));
      if (checksumResponse.statusCode != HttpStatus.ok) {
        throw const HttpException('No se pudo verificar la integridad de la actualización.');
      }
      final checksumText =
          await checksumResponse.transform(utf8.decoder).join();
      final expectedHash = checksumText.trim().split(RegExp(r'\\s+')).first.toLowerCase();
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) {
        throw const FormatException('La suma de verificación publicada no es válida.');
      }

      final actualHash = await sha256.bind(apkFile.openRead()).first;
      if (actualHash.toString() != expectedHash) {
        await apkFile.delete();
        throw const FormatException('La verificación de seguridad del APK no coincide.');
      }
      return apkFile;
    } catch (_) {
      if (await apkFile.exists()) await apkFile.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> install(File apkFile) async {
    await InstallApk().installApk(apkFile.path);
  }
}

class AppUpdateTile extends StatefulWidget {
  const AppUpdateTile({super.key});

  @override
  State<AppUpdateTile> createState() => _AppUpdateTileState();
}

class _AppUpdateTileState extends State<AppUpdateTile> {
  AppUpdateInfo? _update;
  String _installedVersion = 'consultando…';
  bool _checking = false;
  bool _downloading = false;
  String? _message;
  double? _progress;

  @override
  void initState() {
    super.initState();
    _loadInstalledVersion();
    _checkForUpdate();
  }

  Future<void> _loadInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _installedVersion = '${info.version}+${info.buildNumber}');
    } catch (_) {
      if (mounted) setState(() => _installedVersion = 'No disponible');
    }
  }

  Future<void> _checkForUpdate() async {
    if (_checking || _downloading) return;
    setState(() {
      _checking = true;
      _message = null;
    });
    try {
      final update = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _update = update;
        _message = update == null
            ? 'La aplicación está actualizada.'
            : 'Hay una versión nueva disponible.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'No se pudo comprobar la actualización. Revisa tu conexión e inténtalo de nuevo.');
      debugPrint('Error al comprobar actualizaciones: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _downloadAndInstall() async {
    final update = _update;
    if (update == null || _downloading) return;
    setState(() {
      _downloading = true;
      _progress = 0;
      _message = 'Descargando actualización…';
    });
    try {
      final apk = await AppUpdateService.downloadAndVerify(
        update,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _progress = total > 0 ? received / total : null;
            _message = total > 0
                ? 'Descargando: ${(received / total * 100).toStringAsFixed(0)}%'
                : 'Descargando actualización…';
          });
        },
      );
      if (!mounted) return;
      setState(() => _message = 'Descarga verificada. Abriendo el instalador de Android…');
      await AppUpdateService.install(apk);
      if (!mounted) return;
      setState(() => _message = 'Confirma la instalación en Android para completar la actualización.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'No se pudo instalar la actualización. Si Android solicita permiso, permite instalar aplicaciones desde La Sana Doctrina y vuelve a intentarlo.');
      debugPrint('Error al instalar actualización: $error');
    } finally {
      if (mounted) {
        setState(() {
          _downloading = false;
          _progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.system_update_alt, color: navy),
              title: const Text(
                'Actualizar aplicación',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('Versión instalada: $_installedVersion'),
              trailing: _checking
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      tooltip: 'Comprobar actualizaciones',
                      onPressed: _downloading ? null : _checkForUpdate,
                      icon: const Icon(Icons.refresh),
                    ),
            ),
            if (_update != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Disponible: ${_update!.version}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (_update!.releaseNotes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(_update!.releaseNotes),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _downloading ? null : _downloadAndInstall,
                    icon: const Icon(Icons.download),
                    label: const Text('Descargar e instalar'),
                  ),
                ),
              ),
            ],
            if (_downloading)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LinearProgressIndicator(value: _progress),
              ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _message!,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
