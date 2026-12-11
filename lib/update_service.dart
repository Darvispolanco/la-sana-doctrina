import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:apk_sideload/install_apk.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.releaseNotes,
    required this.apkUrl,
    required this.checksumUrl,
    this.expectedSha256,
  });

  final String version;
  final int buildNumber;
  final String releaseNotes;
  final Uri apkUrl;
  final Uri checksumUrl;
  final String? expectedSha256;

  Map<String, dynamic> toJson() => {
        'version': version,
        'buildNumber': buildNumber,
        'releaseNotes': releaseNotes,
        'apkUrl': apkUrl.toString(),
        'checksumUrl': checksumUrl.toString(),
        if (expectedSha256 != null) 'expectedSha256': expectedSha256,
      };

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) => AppUpdateInfo(
        version: json['version'] as String,
        buildNumber: json['buildNumber'] as int,
        releaseNotes: json['releaseNotes'] as String? ?? '',
        apkUrl: Uri.parse(json['apkUrl'] as String),
        checksumUrl: Uri.parse(json['checksumUrl'] as String),
        expectedSha256: json['expectedSha256'] as String?,
      );
}

class PendingAppDownload {
  const PendingAppDownload({
    required this.update,
    required this.downloadId,
    this.verifiedApkPath,
  });

  final AppUpdateInfo update;
  final int downloadId;
  final String? verifiedApkPath;
}

class AppUpdateService {
  static const _releaseApi =
      'https://api.github.com/repos/Darvispolanco/la-sana-doctrina/releases/latest';
  static const _apkAssetName = 'LaSanaDoctrina-latest.apk';
  static const _checksumAssetName = 'LaSanaDoctrina-latest.apk.sha256';
  static const _maxApkBytes = 250 * 1024 * 1024;
  static const _channel = MethodChannel('com.lasanadoctrina/app_updates');
  static const _updateInfoKey = 'pending_app_update_info';
  static const _downloadIdKey = 'pending_app_update_download_id';
  static const _verifiedApkPathKey = 'pending_app_update_verified_apk_path';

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
      final match = RegExp(r'build(\d+)', caseSensitive: false).firstMatch(tag);
      final remoteBuild = int.tryParse(match?.group(1) ?? '');
      if (remoteBuild == null) {
        throw const FormatException(
          'La versión publicada no tiene un número de compilación válido.',
        );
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
        throw const FormatException(
          'La publicación no contiene el APK y su suma de verificación.',
        );
      }

      final apkUrl =
          Uri.tryParse(apkAsset['browser_download_url'] as String? ?? '');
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

      // La huella del propio asset de GitHub es la fuente canónica de verificación.
      final assetDigest = (apkAsset['digest'] as String? ?? '').trim().toLowerCase();
      final digestMatch = RegExp(r'^sha256:([a-f0-9]{64})
    } finally {
      client.close(force: true);
    }
  }

  static const _downloadMetaPrefix = 'resumable_apk_download_';
  static Future<void>? _activeDownload;
  static int? _activeDownloadId;

  static Future<int> enqueueBackgroundDownload(AppUpdateInfo update) async {
    if (!Platform.isAndroid) throw UnsupportedError('La descarga está disponible en Android.');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateInfoKey, jsonEncode(update.toJson()));
    await prefs.setInt(_downloadIdKey, update.buildNumber);
    _startResumableDownload(update, update.buildNumber);
    return update.buildNumber;
  }

  static void _startResumableDownload(AppUpdateInfo update, int id) {
    if (_activeDownloadId == id && _activeDownload != null) return;
    _activeDownloadId = id;
    final task = _runResumableDownload(update);
    _activeDownload = task;
    unawaited(task.whenComplete(() {
      if (_activeDownloadId == id) {
        _activeDownloadId = null;
        _activeDownload = null;
      }
    }));
  }

  static Future<void> _runResumableDownload(AppUpdateInfo update, {bool forceFresh = false}) async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/updates');
    await directory.create(recursive: true);
    final part = File('${directory.path}/LaSanaDoctrina-update-${update.buildNumber}.apk.part');
    final prefs = await SharedPreferences.getInstance();
    final metaKey = '$_downloadMetaPrefix${update.buildNumber}';
    Map<String, dynamic> meta = {};
    final rawMeta = prefs.getString(metaKey);
    if (rawMeta != null) {
      try { meta = jsonDecode(rawMeta) as Map<String, dynamic>; } catch (_) {}
    }

    if (forceFresh) {
      if (await part.exists()) await part.delete();
      await prefs.remove(metaKey);
      await prefs.remove('${metaKey}_complete');
      meta = {};
    }
    var offset = await part.exists() ? await part.length() : 0;
    final previousTotal = (meta['totalBytes'] as num?)?.toInt() ?? 0;
    if (offset > 0 && previousTotal > 0 && offset == previousTotal) {
      await prefs.setBool('${metaKey}_complete', true);
      return;
    }
    if (offset > _maxApkBytes || (previousTotal > 0 && offset > previousTotal)) {
      if (await part.exists()) await part.delete();
      offset = 0;
      meta = {};
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(update.apkUrl);
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater')
        ..set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (offset > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
        final validator = (meta['etag'] as String?) ?? (meta['lastModified'] as String?);
        if (validator != null && validator.isNotEmpty) {
          request.headers.set(HttpHeaders.ifRangeHeader, validator);
        }
      }
      final response = await request.close().timeout(const Duration(seconds: 45));
      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        await response.drain();
        if (!forceFresh) {
          if (await part.exists()) await part.delete();
          await prefs.remove(metaKey);
          await prefs.remove('${metaKey}_complete');
          await _runResumableDownload(update, forceFresh: true);
          return;
        }
        throw const HttpException('El servidor rechazó el rango incluso tras reiniciar la descarga.');
      }
      if (response.statusCode != HttpStatus.ok &&
          response.statusCode != HttpStatus.partialContent) {
        throw HttpException('El servidor respondió ${response.statusCode} al descargar el APK.');
      }

      // Un 200 tras solicitar Range significa que el servidor ignoró el rango
      // o que If-Range detectó un recurso cambiado: se reinicia el archivo.
      if (offset > 0 && response.statusCode == HttpStatus.ok) {
        offset = 0;
        meta = {};
      }

      var total = response.contentLength;
      if (response.statusCode == HttpStatus.partialContent) {
        final header = response.headers.value(HttpHeaders.contentRangeHeader);
        final match = header == null ? null : RegExp(r'^bytes\s+(\d+)-(\d+)/(\d+)$').firstMatch(header);
        if (match == null || int.parse(match.group(1)!) != offset) {
          await response.drain();
          if (!forceFresh) {
            if (await part.exists()) await part.delete();
            await prefs.remove(metaKey);
            await prefs.remove('${metaKey}_complete');
            await _runResumableDownload(update, forceFresh: true);
            return;
          }
          throw const HttpException('El servidor devolvió un rango de bytes incorrecto incluso desde cero.');
        }
        total = int.parse(match.group(3)!);
      }
      if (total <= 0 || total > _maxApkBytes) {
        throw const HttpException('El servidor no informó un tamaño válido para el APK.');
      }

      final etag = response.headers.value(HttpHeaders.etagHeader);
      final modified = response.headers.value(HttpHeaders.lastModifiedHeader);
      meta = {
        'totalBytes': total,
        if (etag != null) 'etag': etag,
        if (modified != null) 'lastModified': modified,
        'buildNumber': update.buildNumber,
      };
      await prefs.setString(metaKey, jsonEncode(meta));

      final sink = part.openWrite(mode: offset > 0 ? FileMode.writeOnlyAppend : FileMode.write);
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          await sink.flush();
          final currentLength = await part.length();
          if (currentLength > total || currentLength > _maxApkBytes) {
            throw const HttpException('La descarga superó el tamaño anunciado por el servidor.');
          }
        }
      } finally {
        await sink.close();
      }

      final downloaded = await part.length();
      if (downloaded != total) {
        throw HttpException('Descarga interrumpida: se conservaron $downloaded de $total bytes para reanudar.');
      }
      await prefs.setBool('${metaKey}_complete', true);
    } catch (error) {
      debugPrint('Descarga detenida; se conserva el fragmento para reanudar: $error');
    } finally {
      client.close(force: true);
    }
  }

  static Future<PendingAppDownload?> readPendingDownload() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_updateInfoKey);
    final id = prefs.getInt(_downloadIdKey);
    if (raw == null || id == null) return null;
    try {
      return PendingAppDownload(
        update: AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        downloadId: id,
        verifiedApkPath: prefs.getString(_verifiedApkPathKey),
      );
    } catch (_) {
      await clearPendingDownload();
      return null;
    }
  }

  static Future<Map<String, dynamic>> queryBackgroundDownload(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_updateInfoKey);
    if (raw == null) return const {'status': 'missing'};
    final update = AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final support = await getApplicationSupportDirectory();
    final part = File('${support.path}/updates/LaSanaDoctrina-update-${update.buildNumber}.apk.part');
    final metaKey = '$_downloadMetaPrefix${update.buildNumber}';
    Map<String, dynamic> meta = {};
    final rawMeta = prefs.getString(metaKey);
    if (rawMeta != null) {
      try { meta = jsonDecode(rawMeta) as Map<String, dynamic>; } catch (_) {}
    }
    final received = await part.exists() ? await part.length() : 0;
    final total = (meta['totalBytes'] as num?)?.toInt() ?? 0;
    final complete = prefs.getBool('${metaKey}_complete') == true;
    if (complete && received > 0 && received == total) {
      return {'status': 'complete', 'bytesDownloaded': received, 'totalBytes': total, 'path': part.path};
    }
    final running = _activeDownloadId == id && _activeDownload != null;
    return {
      'status': running ? 'running' : ((received > 0 || rawMeta != null) ? 'paused' : 'missing'),
      'bytesDownloaded': received,
      'totalBytes': total,
      'path': part.path,
    };
  }

  static Future<File> verifyDownloadedApk(
    AppUpdateInfo update,
    String path,
  ) async {
    final apkFile = File(path);
    if (!await apkFile.exists()) {
      throw const FormatException('Android no encontró el APK descargado.');
    }
    final length = await apkFile.length();
    if (length <= 0 || length > _maxApkBytes) {
      throw const FormatException('El tamaño del APK descargado no es válido.');
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      var expectedHash = update.expectedSha256?.toLowerCase();
      if (expectedHash == null ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) {
        // Compatibilidad con información de descargas guardada por versiones anteriores.
        final request = await client.getUrl(update.checksumUrl);
        request.headers.set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater');
        final response = await request.close().timeout(const Duration(seconds: 25));
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException(
            'No se pudo descargar la suma SHA-256 (HTTP ${response.statusCode}).',
          );
        }
        final checksumText = await response.transform(utf8.decoder).join();
        expectedHash = checksumText.trim().split(RegExp(r'\\s+')).first.toLowerCase();
      }
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) {
        throw const FormatException('La huella SHA-256 publicada no es válida.');
      }

      final actualHash = await sha256.bind(apkFile.openRead()).first;
      if (actualHash.toString() != expectedHash) {
        await apkFile.delete();
        throw const FormatException(
          'La huella SHA-256 del APK no coincide con la publicada por GitHub. Se eliminó el archivo por seguridad.',
        );
      }
      // Copia el APK ya verificado al almacenamiento interno privado de la app.
      // No depende del registro de DownloadManager ni de la carpeta externa.
      final supportDirectory = await getApplicationSupportDirectory();
      final updatesDirectory = Directory('${supportDirectory.path}/updates');
      await updatesDirectory.create(recursive: true);
      final savedApk = File(
        '${updatesDirectory.path}/LaSanaDoctrina-update-${update.buildNumber}.apk',
      );
      final temporaryApk = File('${savedApk.path}.part');
      if (await temporaryApk.exists()) await temporaryApk.delete();
      await apkFile.copy(temporaryApk.path);
      if (await savedApk.exists()) await savedApk.delete();
      final persistentApk = await temporaryApk.rename(savedApk.path);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_verifiedApkPathKey, persistentApk.path);
      return persistentApk;
    } finally {
      client.close(force: true);
    }
  }

  /// Continúa el mismo archivo parcial desde el byte ya guardado.
  static Future<int> restartBackgroundDownload(AppUpdateInfo update, int previousDownloadId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateInfoKey, jsonEncode(update.toJson()));
    await prefs.setInt(_downloadIdKey, update.buildNumber);
    _startResumableDownload(update, update.buildNumber);
    return update.buildNumber;
  }

  static Future<void> clearPendingDownload({int? downloadId}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_updateInfoKey);
    if (raw != null) {
      try {
        final update = AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        final support = await getApplicationSupportDirectory();
        final part = File('${support.path}/updates/LaSanaDoctrina-update-${update.buildNumber}.apk.part');
        if (await part.exists()) await part.delete();
        final metaKey = '$_downloadMetaPrefix${update.buildNumber}';
        await prefs.remove(metaKey);
        await prefs.remove('${metaKey}_complete');
      } catch (_) {}
    }
    final savedPath = prefs.getString(_verifiedApkPathKey);
    if (savedPath != null) {
      try {
        final savedApk = File(savedPath);
        if (await savedApk.exists()) await savedApk.delete();
      } catch (_) {}
    }
    await prefs.remove(_updateInfoKey);
    await prefs.remove(_downloadIdKey);
    await prefs.remove(_verifiedApkPathKey);
  }

  static Future<bool> requestNotificationPermission() async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('requestNotificationPermission') ?? false;
  }

  static Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
  }

  static Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('La instalación de APK solo está disponible en Android.');
    }
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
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

class _AppUpdateTileState extends State<AppUpdateTile> with WidgetsBindingObserver {
  AppUpdateInfo? _update;
  String _installedVersion = 'consultando…';
  bool _checking = false;
  bool _downloading = false;
  bool _downloadPaused = false;
  bool _verifying = false;
  bool _downloadReady = false;
  bool _polling = false;
  bool _waitingForInstallPermission = false;
  bool _installerOpened = false;
  int? _downloadId;
  File? _verifiedApk;
  Timer? _pollTimer;
  String? _message;
  double? _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInstalledVersion();
    _restorePendingDownload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_waitingForInstallPermission) {
      unawaited(_resumeInstallAfterPermission());
    } else if (_installerOpened) {
      unawaited(_handleInstallerReturn());
    }
  }

  Future<void> _handleInstallerReturn() async {
    final update = _update;
    if (update == null || !mounted) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final installedBuild = int.tryParse(info.buildNumber) ?? 0;
      if (installedBuild >= update.buildNumber) {
        await AppUpdateService.clearPendingDownload(downloadId: _downloadId);
        if (!mounted) return;
        setState(() {
          _installerOpened = false;
          _downloadId = null;
          _downloadReady = false;
          _verifiedApk = null;
          _update = null;
          _message = 'Actualización instalada correctamente. La aplicación ya tiene la nueva versión.';
          _installedVersion = '${info.version}+${info.buildNumber}';
        });
      } else {
        _installerOpened = false;
        setState(() {
          _message = 'La instalación no se completó. El APK verificado sigue disponible; pulsa «Aplicar actualización» para volver a intentarlo.';
        });
      }
    } catch (error) {
      _installerOpened = false;
      debugPrint('No se pudo verificar el resultado de la instalación: $error');
    }
  }

  Future<void> _resumeInstallAfterPermission() async {
    if (!_waitingForInstallPermission || _installerOpened || !mounted) return;
    try {
      final allowed = await AppUpdateService.canInstallPackages();
      if (!mounted) return;
      if (allowed) {
        _waitingForInstallPermission = false;
        await _launchVerifiedInstaller();
      } else {
        setState(() {
          _message = 'El permiso sigue desactivado. Activa «Permitir desde esta fuente» y vuelve a la aplicación.';
        });
      }
    } catch (error) {
      debugPrint('No se pudo comprobar el permiso de instalación: $error');
    }
  }

  Future<void> _launchVerifiedInstaller() async {
    final apk = _verifiedApk;
    if (apk == null || !await apk.exists() || _installerOpened) return;
    _installerOpened = true;
    setState(() => _message = 'APK verificado. Abriendo el instalador de Android…');
    try {
      await AppUpdateService.install(apk);
      if (!mounted) return;
      setState(() {
        _message = 'Confirma «Instalar» en Android. Al terminar, Android cerrará la versión anterior y abrirá la aplicación actualizada.';
      });
    } catch (error) {
      _installerOpened = false;
      if (!mounted) return;
      setState(() {
        _message = 'Android no abrió el instalador. Pulsa «Aplicar actualización» para intentarlo de nuevo.';
      });
      debugPrint('Error al abrir el instalador APK: $error');
    }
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

  Future<void> _restorePendingDownload() async {
    try {
      final pending = await AppUpdateService.readPendingDownload();
      if (!mounted || pending == null) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final installedBuild = int.tryParse(packageInfo.buildNumber) ?? 0;
      if (installedBuild >= pending.update.buildNumber) {
        await AppUpdateService.clearPendingDownload(
          downloadId: pending.downloadId,
        );
        return;
      }

      final savedPath = pending.verifiedApkPath;
      if (savedPath != null && savedPath.isNotEmpty) {
        final savedApk = File(savedPath);
        if (await savedApk.exists() && await savedApk.length() > 0) {
          if (!mounted) return;
          setState(() {
            _update = pending.update;
            _downloadId = pending.downloadId;
            _verifiedApk = savedApk;
            _downloadReady = true;
            _downloading = false;
            _progress = null;
            _message = 'La actualización descargada y verificada sigue guardada en este dispositivo. Puedes instalarla sin volver a descargarla.';
          });
          return;
        }
      }

      setState(() {
        _update = pending.update;
        _downloadId = pending.downloadId;
        _message = 'Recuperando el estado de la descarga…';
      });
      await _refreshDownloadStatus();
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = 'No se pudo recuperar el estado de la descarga anterior.';
        });
      }
      debugPrint('Error al recuperar actualización: $error');
    }
  }

  Future<void> _checkForUpdate() async {
    if (_checking || _downloading || _verifying) return;
    setState(() {
      _checking = true;
      _message = null;
    });
    try {
      final update = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _update = update;
        _downloadReady = false;
        _verifiedApk = null;
        _message = update == null
            ? 'La aplicación está actualizada. No hay una actualización completa pendiente.'
            : 'Hay una actualización completa disponible: ${update.version}.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message =
            'No se pudo comprobar si hay una actualización completa. Revisa tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error al comprobar actualización completa: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _startBackgroundDownload() async {
    final update = _update;
    if (update == null || _downloading || _verifying) return;

    setState(() {
      _downloading = true;
      _downloadPaused = false;
      _progress = 0;
      _message =
          'Preparando descarga reanudable. El progreso se conserva aunque cierres la aplicación; podrás continuar al volver.';
    });

    try {
      // Android no tiene un permiso especial para que DownloadManager trabaje
      // en segundo plano. Este permiso solo habilita las notificaciones.
      try {
        await AppUpdateService.requestNotificationPermission();
      } catch (permissionError) {
        debugPrint('Permiso de notificaciones no concedido: $permissionError');
      }
      final id = await AppUpdateService.enqueueBackgroundDownload(update);
      if (!mounted) return;
      setState(() => _downloadId = id);
      _startPolling();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _message = 'No se pudo iniciar la descarga. Comprueba tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error al iniciar descarga en segundo plano: $error');
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    unawaited(_refreshDownloadStatus());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_refreshDownloadStatus()),
    );
  }

  Future<void> _refreshDownloadStatus() async {
    final id = _downloadId;
    final update = _update;
    if (id == null || update == null || _polling || !mounted) return;

    _polling = true;
    try {
      final status = await AppUpdateService.queryBackgroundDownload(id);
      if (!mounted) return;
      final state = status['status'] as String? ?? 'unknown';
      final received = (status['bytesDownloaded'] as num?)?.toInt() ?? 0;
      final total = (status['totalBytes'] as num?)?.toInt() ?? 0;

      if (state == 'running' || state == 'pending' || state == 'paused') {
        setState(() {
          _downloadPaused = state == 'paused';
          _downloading = state != 'paused';
          _progress = total > 0 ? (received / total).clamp(0.0, 1.0).toDouble() : null;
          _message = state == 'paused'
              ? 'La descarga está pausada. El archivo parcial permanece guardado; pulsa «Reanudar descarga» para continuar desde el último byte conservado.'
              : total > 0
                  ? 'Descargando: ${(received / total * 100).toStringAsFixed(0)}%. Si cierras la aplicación, el progreso quedará guardado para reanudarlo al volver.'
                  : 'Descargando. Si cierras la aplicación, el progreso quedará guardado para reanudarlo al volver.';
        });
        return;
      }

      if (state == 'complete') {
        _pollTimer?.cancel();
        final path = status['path'] as String?;
        if (path == null || path.isEmpty) {
          throw const FormatException('Android terminó la descarga, pero no devolvió la ruta del APK.');
        }
        await _verifyAndPrepare(update, path);
        return;
      }

      if (state == 'failed' || state == 'missing') {
        _pollTimer?.cancel();
        await AppUpdateService.clearPendingDownload(downloadId: id);
        if (!mounted) return;
        setState(() {
          _downloadId = null;
          _downloading = false;
          _downloadPaused = false;
          _progress = null;
          _message =
              'La descarga no pudo completarse. Comprueba tu conexión y vuelve a intentarlo.';
        });
        return;
      }

      setState(() {
        _message = 'Comprobando el estado de la descarga…';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = null;
        _message = 'No se pudo comprobar la descarga. Vuelve a abrir esta sección para recuperarla.';
      });
      _pollTimer?.cancel();
      debugPrint('Error consultando descarga: $error');
    } finally {
      _polling = false;
    }
  }

  Future<void> _verifyAndPrepare(AppUpdateInfo update, String path) async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
      _downloading = false;
      _progress = null;
      _message = 'Descarga terminada. Verificando la integridad del APK…';
    });
    try {
      final file = await AppUpdateService.verifyDownloadedApk(update, path);
      if (!mounted) return;
      setState(() {
        _verifiedApk = file;
        _downloadReady = true;
        _message = 'Actualización descargada y verificada. Pulsa «Instalar actualización» para abrir el instalador seguro de Android.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo verificar el archivo descargado. La actualización no se instalará.';
        _downloadReady = false;
      });
      debugPrint('Error verificando APK descargado: $error');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _installVerifiedUpdate() async {
    final apk = _verifiedApk;
    if (apk == null || !_downloadReady) return;
    try {
      final allowed = await AppUpdateService.canInstallPackages();
      if (!mounted) return;
      if (!allowed) {
        _waitingForInstallPermission = true;
        setState(() {
          _message = 'Para instalar la actualización completa, Android necesita autorización para instalar aplicaciones de esta fuente. Abriendo ajustes…';
        });
        await AppUpdateService.openInstallPermissionSettings();
        return;
      }
      await _launchVerifiedInstaller();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo abrir el permiso o el instalador de Android. Revisa los ajustes de instalación.';
      });
      debugPrint('Error al instalar actualización: $error');
    }
  }

  Future<void> _retryPausedDownload() async {
    final update = _update;
    final oldId = _downloadId;
    if (update == null || oldId == null || _downloading || _verifying) return;
    if (_polling) {
      setState(() => _message = 'Espera un momento mientras se actualiza el estado de la descarga.');
      return;
    }

    _pollTimer?.cancel();
    setState(() {
      _downloading = true;
      _downloadPaused = false;
      _progress = 0;
      _message = 'Reanudando la misma descarga desde el byte guardado. Solo se solicitarán los datos restantes.';
    });

    try {
      final newId = await AppUpdateService.restartBackgroundDownload(update, oldId);
      if (!mounted) return;
      setState(() => _downloadId = newId);
      _startPolling();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadPaused = true;
        _message = 'No se pudo reiniciar la descarga. Comprueba tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error al reintentar descarga pausada: $error');
    }
  }

  Future<void> _downloadOrInstall() async {
    if (_downloadReady) {
      await _installVerifiedUpdate();
    } else if (_downloadPaused && _downloadId != null) {
      await _retryPausedDownload();
    } else if (_downloadId != null) {
      _startPolling();
    } else {
      await _startBackgroundDownload();
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    final hasUpdate = _update != null;
    final buttonLabel = _checking
        ? 'Comprobando…'
        : _verifying
            ? 'Verificando…'
            : _downloading
                ? 'Descargando en segundo plano…'
                : _downloadReady
                    ? 'Instalar actualización'
                    : _downloadPaused
                        ? 'Reanudar descarga'
                        : hasUpdate
                        ? 'Descargar actualización'
                        : 'Comprobar actualizaciones';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 15,
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  child: Text(
                    '1',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Actualización completa de la aplicación',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                Text(
                  _installedVersion,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (hasUpdate) ...[
              Text(
                'Hay una actualización completa disponible: ${_update!.version}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (_update!.releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(_update!.releaseNotes),
              ],
            ],
            if (_downloading) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: _progress),
            ],
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(
                _message!,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _checking || _verifying
                  ? null
                  : _downloading
                      ? null
                      : hasUpdate
                          ? _downloadOrInstall
                          : _checkForUpdate,
              icon: Icon(
                _downloadReady
                    ? Icons.system_update_alt
                    : _downloadPaused
                        ? Icons.refresh
                        : hasUpdate
                        ? Icons.download
                        : Icons.refresh,
              ),
              label: Text(buttonLabel),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Busca y descarga automáticamente parches compatibles al iniciar la app.
class ShorebirdPatchService {
  static final ShorebirdUpdater _updater = ShorebirdUpdater();

  static Future<void> checkAndDownload() async {
    if (!_updater.isAvailable) return;
    try {
      final status = await _updater.checkForUpdate();
      if (status == UpdateStatus.outdated) {
        await _updater.update();
        debugPrint('Parche Shorebird descargado; se aplicará al próximo inicio.');
      } else if (status == UpdateStatus.restartRequired) {
        debugPrint('Hay un parche Shorebird preparado para aplicarse al reiniciar.');
      }
    } catch (error, stackTrace) {
      debugPrint('La comprobación automática de Shorebird no se pudo completar: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}

/// Comprueba y descarga parches Dart publicados para la versión Shorebird instalada.
/// No descarga APK ni solicita reinstalar la aplicación.
class ShorebirdPatchTile extends StatefulWidget {
  const ShorebirdPatchTile({super.key});

  @override
  State<ShorebirdPatchTile> createState() => _ShorebirdPatchTileState();
}

class _ShorebirdPatchTileState extends State<ShorebirdPatchTile> {
  final ShorebirdUpdater _updater = ShorebirdUpdater();
  bool _checking = false;
  bool _downloading = false;
  bool _available = false;
  bool _restartRequired = false;
  int? _currentPatch;
  String _message = 'Comprueba si hay una actualización parcial disponible.';

  @override
  void initState() {
    super.initState();
    _readPatchState();
  }

  Future<void> _readPatchState() async {
    if (!_updater.isAvailable) {
      if (mounted) {
        setState(() {
          _message = 'Esta instalación todavía no incluye el actualizador Shorebird. Se necesita instalar una vez la versión base compatible; después recibirá parches parciales sin reinstalar el APK.';
        });
      }
      return;
    }
    try {
      final current = await _updater.readCurrentPatch();
      final next = await _updater.readNextPatch();
      if (!mounted) return;
      setState(() {
        _currentPatch = current?.number;
        _restartRequired = current?.number != next?.number;
        if (_restartRequired) {
          _message = 'El parche ${next?.number ?? 'base'} está preparado. Cierra completamente y vuelve a abrir la aplicación para aplicarlo.';
        }
      });
    } catch (error) {
      debugPrint('No se pudo leer el estado del parche Shorebird: $error');
    }
  }

  Future<void> _checkPatch() async {
    if (_checking || _downloading) return;
    if (!_updater.isAvailable) {
      setState(() {
        _message = 'Esta instalación no es compatible con parches parciales. Instala una vez la versión base compatible de La Sana Doctrina.';
      });
      return;
    }
    setState(() {
      _checking = true;
      _message = 'Comprobando parches parciales…';
      _available = false;
    });
    try {
      final status = await _updater.checkForUpdate();
      if (!mounted) return;
      switch (status) {
        case UpdateStatus.outdated:
          setState(() {
            _available = true;
            _message = 'Hay una actualización parcial disponible. Puedes descargarla ahora.';
          });
          break;
        case UpdateStatus.restartRequired:
          await _readPatchState();
          if (mounted) {
            setState(() {
              _restartRequired = true;
              _message = 'Hay un parche descargado y listo. Cierra completamente y vuelve a abrir la aplicación para aplicarlo.';
            });
          }
          break;
        case UpdateStatus.upToDate:
          setState(() {
            _message = 'La aplicación está actualizada. No hay parches parciales pendientes.';
          });
          break;
        case UpdateStatus.unavailable:
          setState(() {
            _message = 'El actualizador no está disponible en esta instalación. Instala una vez la versión base compatible.';
          });
          break;
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo comprobar el parche. Verifica tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error comprobando parche Shorebird: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _downloadPatch() async {
    if (_downloading || !_available) return;
    setState(() {
      _downloading = true;
      _message = 'Descargando y verificando la actualización parcial…';
    });
    try {
      await _updater.update();
      final current = await _updater.readCurrentPatch();
      final next = await _updater.readNextPatch();
      if (!mounted) return;
      setState(() {
        _currentPatch = current?.number;
        _available = false;
        _restartRequired = current?.number != next?.number;
        _message = _restartRequired
            ? 'Parche descargado correctamente. Cierra completamente y vuelve a abrir la aplicación para aplicar los cambios.'
            : 'La comprobación terminó. No hay un parche nuevo pendiente de reinicio.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo descargar el parche. La aplicación conserva su versión actual; inténtalo de nuevo con conexión.';
      });
      debugPrint('Error descargando parche Shorebird: $error');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    final buttonLabel = _checking
        ? 'Comprobando…'
        : _downloading
            ? 'Descargando parche…'
            : _available
                ? 'Descargar actualización parcial'
                : _restartRequired
                    ? 'Comprobar estado del parche'
                    : 'Comprobar actualizaciones parciales';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.system_update_alt, color: navy, size: 27),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Parche parcial de código',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                if (_currentPatch != null)
                  Text(
                    'Parche $_currentPatch',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _message,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            if (_downloading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _checking || _downloading
                  ? null
                  : _available
                      ? _downloadPatch
                      : _checkPatch,
              icon: Icon(_available ? Icons.download : Icons.refresh),
              label: Text(buttonLabel),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
).firstMatch(assetDigest);
      if (digestMatch == null) {
        throw const FormatException(
          'GitHub no publicó una huella SHA-256 válida para el APK.',
        );
      }

      return AppUpdateInfo(
        version: (payload['name'] as String? ?? tag).trim(),
        buildNumber: remoteBuild,
        releaseNotes: (payload['body'] as String? ?? '').trim(),
        apkUrl: apkUrl,
        checksumUrl: checksumUrl,
        expectedSha256: digestMatch.group(1),
      );
    } finally {
      client.close(force: true);
    }
  }

  static const _downloadMetaPrefix = 'resumable_apk_download_';
  static Future<void>? _activeDownload;
  static int? _activeDownloadId;

  static Future<int> enqueueBackgroundDownload(AppUpdateInfo update) async {
    if (!Platform.isAndroid) throw UnsupportedError('La descarga está disponible en Android.');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateInfoKey, jsonEncode(update.toJson()));
    await prefs.setInt(_downloadIdKey, update.buildNumber);
    _startResumableDownload(update, update.buildNumber);
    return update.buildNumber;
  }

  static void _startResumableDownload(AppUpdateInfo update, int id) {
    if (_activeDownloadId == id && _activeDownload != null) return;
    _activeDownloadId = id;
    final task = _runResumableDownload(update);
    _activeDownload = task;
    unawaited(task.whenComplete(() {
      if (_activeDownloadId == id) {
        _activeDownloadId = null;
        _activeDownload = null;
      }
    }));
  }

  static Future<void> _runResumableDownload(AppUpdateInfo update, {bool forceFresh = false}) async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/updates');
    await directory.create(recursive: true);
    final part = File('${directory.path}/LaSanaDoctrina-update-${update.buildNumber}.apk.part');
    final prefs = await SharedPreferences.getInstance();
    final metaKey = '$_downloadMetaPrefix${update.buildNumber}';
    Map<String, dynamic> meta = {};
    final rawMeta = prefs.getString(metaKey);
    if (rawMeta != null) {
      try { meta = jsonDecode(rawMeta) as Map<String, dynamic>; } catch (_) {}
    }

    if (forceFresh) {
      if (await part.exists()) await part.delete();
      await prefs.remove(metaKey);
      await prefs.remove('${metaKey}_complete');
      meta = {};
    }
    var offset = await part.exists() ? await part.length() : 0;
    final previousTotal = (meta['totalBytes'] as num?)?.toInt() ?? 0;
    if (offset > 0 && previousTotal > 0 && offset == previousTotal) {
      await prefs.setBool('${metaKey}_complete', true);
      return;
    }
    if (offset > _maxApkBytes || (previousTotal > 0 && offset > previousTotal)) {
      if (await part.exists()) await part.delete();
      offset = 0;
      meta = {};
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(update.apkUrl);
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater')
        ..set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (offset > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
        final validator = (meta['etag'] as String?) ?? (meta['lastModified'] as String?);
        if (validator != null && validator.isNotEmpty) {
          request.headers.set(HttpHeaders.ifRangeHeader, validator);
        }
      }
      final response = await request.close().timeout(const Duration(seconds: 45));
      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        await response.drain();
        if (!forceFresh) {
          if (await part.exists()) await part.delete();
          await prefs.remove(metaKey);
          await prefs.remove('${metaKey}_complete');
          await _runResumableDownload(update, forceFresh: true);
          return;
        }
        throw const HttpException('El servidor rechazó el rango incluso tras reiniciar la descarga.');
      }
      if (response.statusCode != HttpStatus.ok &&
          response.statusCode != HttpStatus.partialContent) {
        throw HttpException('El servidor respondió ${response.statusCode} al descargar el APK.');
      }

      // Un 200 tras solicitar Range significa que el servidor ignoró el rango
      // o que If-Range detectó un recurso cambiado: se reinicia el archivo.
      if (offset > 0 && response.statusCode == HttpStatus.ok) {
        offset = 0;
        meta = {};
      }

      var total = response.contentLength;
      if (response.statusCode == HttpStatus.partialContent) {
        final header = response.headers.value(HttpHeaders.contentRangeHeader);
        final match = header == null ? null : RegExp(r'^bytes\s+(\d+)-(\d+)/(\d+)$').firstMatch(header);
        if (match == null || int.parse(match.group(1)!) != offset) {
          await response.drain();
          if (!forceFresh) {
            if (await part.exists()) await part.delete();
            await prefs.remove(metaKey);
            await prefs.remove('${metaKey}_complete');
            await _runResumableDownload(update, forceFresh: true);
            return;
          }
          throw const HttpException('El servidor devolvió un rango de bytes incorrecto incluso desde cero.');
        }
        total = int.parse(match.group(3)!);
      }
      if (total <= 0 || total > _maxApkBytes) {
        throw const HttpException('El servidor no informó un tamaño válido para el APK.');
      }

      final etag = response.headers.value(HttpHeaders.etagHeader);
      final modified = response.headers.value(HttpHeaders.lastModifiedHeader);
      meta = {
        'totalBytes': total,
        if (etag != null) 'etag': etag,
        if (modified != null) 'lastModified': modified,
        'buildNumber': update.buildNumber,
      };
      await prefs.setString(metaKey, jsonEncode(meta));

      final sink = part.openWrite(mode: offset > 0 ? FileMode.writeOnlyAppend : FileMode.write);
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          await sink.flush();
          final currentLength = await part.length();
          if (currentLength > total || currentLength > _maxApkBytes) {
            throw const HttpException('La descarga superó el tamaño anunciado por el servidor.');
          }
        }
      } finally {
        await sink.close();
      }

      final downloaded = await part.length();
      if (downloaded != total) {
        throw HttpException('Descarga interrumpida: se conservaron $downloaded de $total bytes para reanudar.');
      }
      await prefs.setBool('${metaKey}_complete', true);
    } catch (error) {
      debugPrint('Descarga detenida; se conserva el fragmento para reanudar: $error');
    } finally {
      client.close(force: true);
    }
  }

  static Future<PendingAppDownload?> readPendingDownload() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_updateInfoKey);
    final id = prefs.getInt(_downloadIdKey);
    if (raw == null || id == null) return null;
    try {
      return PendingAppDownload(
        update: AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        downloadId: id,
        verifiedApkPath: prefs.getString(_verifiedApkPathKey),
      );
    } catch (_) {
      await clearPendingDownload();
      return null;
    }
  }

  static Future<Map<String, dynamic>> queryBackgroundDownload(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_updateInfoKey);
    if (raw == null) return const {'status': 'missing'};
    final update = AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final support = await getApplicationSupportDirectory();
    final part = File('${support.path}/updates/LaSanaDoctrina-update-${update.buildNumber}.apk.part');
    final metaKey = '$_downloadMetaPrefix${update.buildNumber}';
    Map<String, dynamic> meta = {};
    final rawMeta = prefs.getString(metaKey);
    if (rawMeta != null) {
      try { meta = jsonDecode(rawMeta) as Map<String, dynamic>; } catch (_) {}
    }
    final received = await part.exists() ? await part.length() : 0;
    final total = (meta['totalBytes'] as num?)?.toInt() ?? 0;
    final complete = prefs.getBool('${metaKey}_complete') == true;
    if (complete && received > 0 && received == total) {
      return {'status': 'complete', 'bytesDownloaded': received, 'totalBytes': total, 'path': part.path};
    }
    final running = _activeDownloadId == id && _activeDownload != null;
    return {
      'status': running ? 'running' : ((received > 0 || rawMeta != null) ? 'paused' : 'missing'),
      'bytesDownloaded': received,
      'totalBytes': total,
      'path': part.path,
    };
  }

  static Future<File> verifyDownloadedApk(
    AppUpdateInfo update,
    String path,
  ) async {
    final apkFile = File(path);
    if (!await apkFile.exists()) {
      throw const FormatException('Android no encontró el APK descargado.');
    }
    final length = await apkFile.length();
    if (length <= 0 || length > _maxApkBytes) {
      throw const FormatException('El tamaño del APK descargado no es válido.');
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(update.checksumUrl);
      request.headers.set(HttpHeaders.userAgentHeader, 'LaSanaDoctrina-App-Updater');
      final response = await request.close().timeout(const Duration(seconds: 25));
      if (response.statusCode != HttpStatus.ok) {
        throw const HttpException(
          'No se pudo descargar la verificación de integridad del APK.',
        );
      }
      final checksumText = await response.transform(utf8.decoder).join();
      final expectedHash =
          checksumText.trim().split(RegExp(r'\s+')).first.toLowerCase();
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(expectedHash)) {
        throw const FormatException('La suma de verificación publicada no es válida.');
      }

      final actualHash = await sha256.bind(apkFile.openRead()).first;
      if (actualHash.toString() != expectedHash) {
        await apkFile.delete();
        throw const FormatException(
          'La verificación de seguridad del APK no coincide. Se eliminó el archivo.',
        );
      }
      // Copia el APK ya verificado al almacenamiento interno privado de la app.
      // No depende del registro de DownloadManager ni de la carpeta externa.
      final supportDirectory = await getApplicationSupportDirectory();
      final updatesDirectory = Directory('${supportDirectory.path}/updates');
      await updatesDirectory.create(recursive: true);
      final savedApk = File(
        '${updatesDirectory.path}/LaSanaDoctrina-update-${update.buildNumber}.apk',
      );
      final temporaryApk = File('${savedApk.path}.part');
      if (await temporaryApk.exists()) await temporaryApk.delete();
      await apkFile.copy(temporaryApk.path);
      if (await savedApk.exists()) await savedApk.delete();
      final persistentApk = await temporaryApk.rename(savedApk.path);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_verifiedApkPathKey, persistentApk.path);
      return persistentApk;
    } finally {
      client.close(force: true);
    }
  }

  /// Continúa el mismo archivo parcial desde el byte ya guardado.
  static Future<int> restartBackgroundDownload(AppUpdateInfo update, int previousDownloadId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateInfoKey, jsonEncode(update.toJson()));
    await prefs.setInt(_downloadIdKey, update.buildNumber);
    _startResumableDownload(update, update.buildNumber);
    return update.buildNumber;
  }

  static Future<void> clearPendingDownload({int? downloadId}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_updateInfoKey);
    if (raw != null) {
      try {
        final update = AppUpdateInfo.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        final support = await getApplicationSupportDirectory();
        final part = File('${support.path}/updates/LaSanaDoctrina-update-${update.buildNumber}.apk.part');
        if (await part.exists()) await part.delete();
        final metaKey = '$_downloadMetaPrefix${update.buildNumber}';
        await prefs.remove(metaKey);
        await prefs.remove('${metaKey}_complete');
      } catch (_) {}
    }
    final savedPath = prefs.getString(_verifiedApkPathKey);
    if (savedPath != null) {
      try {
        final savedApk = File(savedPath);
        if (await savedApk.exists()) await savedApk.delete();
      } catch (_) {}
    }
    await prefs.remove(_updateInfoKey);
    await prefs.remove(_downloadIdKey);
    await prefs.remove(_verifiedApkPathKey);
  }

  static Future<bool> requestNotificationPermission() async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('requestNotificationPermission') ?? false;
  }

  static Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
  }

  static Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('La instalación de APK solo está disponible en Android.');
    }
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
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

class _AppUpdateTileState extends State<AppUpdateTile> with WidgetsBindingObserver {
  AppUpdateInfo? _update;
  String _installedVersion = 'consultando…';
  bool _checking = false;
  bool _downloading = false;
  bool _downloadPaused = false;
  bool _verifying = false;
  bool _downloadReady = false;
  bool _polling = false;
  bool _waitingForInstallPermission = false;
  bool _installerOpened = false;
  int? _downloadId;
  File? _verifiedApk;
  Timer? _pollTimer;
  String? _message;
  double? _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInstalledVersion();
    _restorePendingDownload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_waitingForInstallPermission) {
      unawaited(_resumeInstallAfterPermission());
    } else if (_installerOpened) {
      unawaited(_handleInstallerReturn());
    }
  }

  Future<void> _handleInstallerReturn() async {
    final update = _update;
    if (update == null || !mounted) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final installedBuild = int.tryParse(info.buildNumber) ?? 0;
      if (installedBuild >= update.buildNumber) {
        await AppUpdateService.clearPendingDownload(downloadId: _downloadId);
        if (!mounted) return;
        setState(() {
          _installerOpened = false;
          _downloadId = null;
          _downloadReady = false;
          _verifiedApk = null;
          _update = null;
          _message = 'Actualización instalada correctamente. La aplicación ya tiene la nueva versión.';
          _installedVersion = '${info.version}+${info.buildNumber}';
        });
      } else {
        _installerOpened = false;
        setState(() {
          _message = 'La instalación no se completó. El APK verificado sigue disponible; pulsa «Aplicar actualización» para volver a intentarlo.';
        });
      }
    } catch (error) {
      _installerOpened = false;
      debugPrint('No se pudo verificar el resultado de la instalación: $error');
    }
  }

  Future<void> _resumeInstallAfterPermission() async {
    if (!_waitingForInstallPermission || _installerOpened || !mounted) return;
    try {
      final allowed = await AppUpdateService.canInstallPackages();
      if (!mounted) return;
      if (allowed) {
        _waitingForInstallPermission = false;
        await _launchVerifiedInstaller();
      } else {
        setState(() {
          _message = 'El permiso sigue desactivado. Activa «Permitir desde esta fuente» y vuelve a la aplicación.';
        });
      }
    } catch (error) {
      debugPrint('No se pudo comprobar el permiso de instalación: $error');
    }
  }

  Future<void> _launchVerifiedInstaller() async {
    final apk = _verifiedApk;
    if (apk == null || !await apk.exists() || _installerOpened) return;
    _installerOpened = true;
    setState(() => _message = 'APK verificado. Abriendo el instalador de Android…');
    try {
      await AppUpdateService.install(apk);
      if (!mounted) return;
      setState(() {
        _message = 'Confirma «Instalar» en Android. Al terminar, Android cerrará la versión anterior y abrirá la aplicación actualizada.';
      });
    } catch (error) {
      _installerOpened = false;
      if (!mounted) return;
      setState(() {
        _message = 'Android no abrió el instalador. Pulsa «Aplicar actualización» para intentarlo de nuevo.';
      });
      debugPrint('Error al abrir el instalador APK: $error');
    }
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

  Future<void> _restorePendingDownload() async {
    try {
      final pending = await AppUpdateService.readPendingDownload();
      if (!mounted || pending == null) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final installedBuild = int.tryParse(packageInfo.buildNumber) ?? 0;
      if (installedBuild >= pending.update.buildNumber) {
        await AppUpdateService.clearPendingDownload(
          downloadId: pending.downloadId,
        );
        return;
      }

      final savedPath = pending.verifiedApkPath;
      if (savedPath != null && savedPath.isNotEmpty) {
        final savedApk = File(savedPath);
        if (await savedApk.exists() && await savedApk.length() > 0) {
          if (!mounted) return;
          setState(() {
            _update = pending.update;
            _downloadId = pending.downloadId;
            _verifiedApk = savedApk;
            _downloadReady = true;
            _downloading = false;
            _progress = null;
            _message = 'La actualización descargada y verificada sigue guardada en este dispositivo. Puedes instalarla sin volver a descargarla.';
          });
          return;
        }
      }

      setState(() {
        _update = pending.update;
        _downloadId = pending.downloadId;
        _message = 'Recuperando el estado de la descarga…';
      });
      await _refreshDownloadStatus();
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = 'No se pudo recuperar el estado de la descarga anterior.';
        });
      }
      debugPrint('Error al recuperar actualización: $error');
    }
  }

  Future<void> _checkForUpdate() async {
    if (_checking || _downloading || _verifying) return;
    setState(() {
      _checking = true;
      _message = null;
    });
    try {
      final update = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _update = update;
        _downloadReady = false;
        _verifiedApk = null;
        _message = update == null
            ? 'La aplicación está actualizada. No hay una actualización completa pendiente.'
            : 'Hay una actualización completa disponible: ${update.version}.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message =
            'No se pudo comprobar si hay una actualización completa. Revisa tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error al comprobar actualización completa: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _startBackgroundDownload() async {
    final update = _update;
    if (update == null || _downloading || _verifying) return;

    setState(() {
      _downloading = true;
      _downloadPaused = false;
      _progress = 0;
      _message =
          'Preparando descarga reanudable. El progreso se conserva aunque cierres la aplicación; podrás continuar al volver.';
    });

    try {
      // Android no tiene un permiso especial para que DownloadManager trabaje
      // en segundo plano. Este permiso solo habilita las notificaciones.
      try {
        await AppUpdateService.requestNotificationPermission();
      } catch (permissionError) {
        debugPrint('Permiso de notificaciones no concedido: $permissionError');
      }
      final id = await AppUpdateService.enqueueBackgroundDownload(update);
      if (!mounted) return;
      setState(() => _downloadId = id);
      _startPolling();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _message = 'No se pudo iniciar la descarga. Comprueba tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error al iniciar descarga en segundo plano: $error');
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    unawaited(_refreshDownloadStatus());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_refreshDownloadStatus()),
    );
  }

  Future<void> _refreshDownloadStatus() async {
    final id = _downloadId;
    final update = _update;
    if (id == null || update == null || _polling || !mounted) return;

    _polling = true;
    try {
      final status = await AppUpdateService.queryBackgroundDownload(id);
      if (!mounted) return;
      final state = status['status'] as String? ?? 'unknown';
      final received = (status['bytesDownloaded'] as num?)?.toInt() ?? 0;
      final total = (status['totalBytes'] as num?)?.toInt() ?? 0;

      if (state == 'running' || state == 'pending' || state == 'paused') {
        setState(() {
          _downloadPaused = state == 'paused';
          _downloading = state != 'paused';
          _progress = total > 0 ? (received / total).clamp(0.0, 1.0).toDouble() : null;
          _message = state == 'paused'
              ? 'La descarga está pausada. El archivo parcial permanece guardado; pulsa «Reanudar descarga» para continuar desde el último byte conservado.'
              : total > 0
                  ? 'Descargando: ${(received / total * 100).toStringAsFixed(0)}%. Si cierras la aplicación, el progreso quedará guardado para reanudarlo al volver.'
                  : 'Descargando. Si cierras la aplicación, el progreso quedará guardado para reanudarlo al volver.';
        });
        return;
      }

      if (state == 'complete') {
        _pollTimer?.cancel();
        final path = status['path'] as String?;
        if (path == null || path.isEmpty) {
          throw const FormatException('Android terminó la descarga, pero no devolvió la ruta del APK.');
        }
        await _verifyAndPrepare(update, path);
        return;
      }

      if (state == 'failed' || state == 'missing') {
        _pollTimer?.cancel();
        await AppUpdateService.clearPendingDownload(downloadId: id);
        if (!mounted) return;
        setState(() {
          _downloadId = null;
          _downloading = false;
          _downloadPaused = false;
          _progress = null;
          _message =
              'La descarga no pudo completarse. Comprueba tu conexión y vuelve a intentarlo.';
        });
        return;
      }

      setState(() {
        _message = 'Comprobando el estado de la descarga…';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = null;
        _message = 'No se pudo comprobar la descarga. Vuelve a abrir esta sección para recuperarla.';
      });
      _pollTimer?.cancel();
      debugPrint('Error consultando descarga: $error');
    } finally {
      _polling = false;
    }
  }

  Future<void> _verifyAndPrepare(AppUpdateInfo update, String path) async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
      _downloading = false;
      _progress = null;
      _message = 'Descarga terminada. Verificando la integridad del APK…';
    });
    try {
      final file = await AppUpdateService.verifyDownloadedApk(update, path);
      if (!mounted) return;
      setState(() {
        _verifiedApk = file;
        _downloadReady = true;
        _message = 'Actualización descargada y verificada. Pulsa «Instalar actualización» para abrir el instalador seguro de Android.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo verificar el archivo descargado. La actualización no se instalará.';
        _downloadReady = false;
      });
      debugPrint('Error verificando APK descargado: $error');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _installVerifiedUpdate() async {
    final apk = _verifiedApk;
    if (apk == null || !_downloadReady) return;
    try {
      final allowed = await AppUpdateService.canInstallPackages();
      if (!mounted) return;
      if (!allowed) {
        _waitingForInstallPermission = true;
        setState(() {
          _message = 'Para instalar la actualización completa, Android necesita autorización para instalar aplicaciones de esta fuente. Abriendo ajustes…';
        });
        await AppUpdateService.openInstallPermissionSettings();
        return;
      }
      await _launchVerifiedInstaller();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo abrir el permiso o el instalador de Android. Revisa los ajustes de instalación.';
      });
      debugPrint('Error al instalar actualización: $error');
    }
  }

  Future<void> _retryPausedDownload() async {
    final update = _update;
    final oldId = _downloadId;
    if (update == null || oldId == null || _downloading || _verifying) return;
    if (_polling) {
      setState(() => _message = 'Espera un momento mientras se actualiza el estado de la descarga.');
      return;
    }

    _pollTimer?.cancel();
    setState(() {
      _downloading = true;
      _downloadPaused = false;
      _progress = 0;
      _message = 'Reanudando la misma descarga desde el byte guardado. Solo se solicitarán los datos restantes.';
    });

    try {
      final newId = await AppUpdateService.restartBackgroundDownload(update, oldId);
      if (!mounted) return;
      setState(() => _downloadId = newId);
      _startPolling();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadPaused = true;
        _message = 'No se pudo reiniciar la descarga. Comprueba tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error al reintentar descarga pausada: $error');
    }
  }

  Future<void> _downloadOrInstall() async {
    if (_downloadReady) {
      await _installVerifiedUpdate();
    } else if (_downloadPaused && _downloadId != null) {
      await _retryPausedDownload();
    } else if (_downloadId != null) {
      _startPolling();
    } else {
      await _startBackgroundDownload();
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    final hasUpdate = _update != null;
    final buttonLabel = _checking
        ? 'Comprobando…'
        : _verifying
            ? 'Verificando…'
            : _downloading
                ? 'Descargando en segundo plano…'
                : _downloadReady
                    ? 'Instalar actualización'
                    : _downloadPaused
                        ? 'Reanudar descarga'
                        : hasUpdate
                        ? 'Descargar actualización'
                        : 'Comprobar actualizaciones';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 15,
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  child: Text(
                    '1',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Actualización completa de la aplicación',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                Text(
                  _installedVersion,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (hasUpdate) ...[
              Text(
                'Hay una actualización completa disponible: ${_update!.version}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (_update!.releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(_update!.releaseNotes),
              ],
            ],
            if (_downloading) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: _progress),
            ],
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(
                _message!,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _checking || _verifying
                  ? null
                  : _downloading
                      ? null
                      : hasUpdate
                          ? _downloadOrInstall
                          : _checkForUpdate,
              icon: Icon(
                _downloadReady
                    ? Icons.system_update_alt
                    : _downloadPaused
                        ? Icons.refresh
                        : hasUpdate
                        ? Icons.download
                        : Icons.refresh,
              ),
              label: Text(buttonLabel),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Busca y descarga automáticamente parches compatibles al iniciar la app.
class ShorebirdPatchService {
  static final ShorebirdUpdater _updater = ShorebirdUpdater();

  static Future<void> checkAndDownload() async {
    if (!_updater.isAvailable) return;
    try {
      final status = await _updater.checkForUpdate();
      if (status == UpdateStatus.outdated) {
        await _updater.update();
        debugPrint('Parche Shorebird descargado; se aplicará al próximo inicio.');
      } else if (status == UpdateStatus.restartRequired) {
        debugPrint('Hay un parche Shorebird preparado para aplicarse al reiniciar.');
      }
    } catch (error, stackTrace) {
      debugPrint('La comprobación automática de Shorebird no se pudo completar: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}

/// Comprueba y descarga parches Dart publicados para la versión Shorebird instalada.
/// No descarga APK ni solicita reinstalar la aplicación.
class ShorebirdPatchTile extends StatefulWidget {
  const ShorebirdPatchTile({super.key});

  @override
  State<ShorebirdPatchTile> createState() => _ShorebirdPatchTileState();
}

class _ShorebirdPatchTileState extends State<ShorebirdPatchTile> {
  final ShorebirdUpdater _updater = ShorebirdUpdater();
  bool _checking = false;
  bool _downloading = false;
  bool _available = false;
  bool _restartRequired = false;
  int? _currentPatch;
  String _message = 'Comprueba si hay una actualización parcial disponible.';

  @override
  void initState() {
    super.initState();
    _readPatchState();
  }

  Future<void> _readPatchState() async {
    if (!_updater.isAvailable) {
      if (mounted) {
        setState(() {
          _message = 'Esta instalación todavía no incluye el actualizador Shorebird. Se necesita instalar una vez la versión base compatible; después recibirá parches parciales sin reinstalar el APK.';
        });
      }
      return;
    }
    try {
      final current = await _updater.readCurrentPatch();
      final next = await _updater.readNextPatch();
      if (!mounted) return;
      setState(() {
        _currentPatch = current?.number;
        _restartRequired = current?.number != next?.number;
        if (_restartRequired) {
          _message = 'El parche ${next?.number ?? 'base'} está preparado. Cierra completamente y vuelve a abrir la aplicación para aplicarlo.';
        }
      });
    } catch (error) {
      debugPrint('No se pudo leer el estado del parche Shorebird: $error');
    }
  }

  Future<void> _checkPatch() async {
    if (_checking || _downloading) return;
    if (!_updater.isAvailable) {
      setState(() {
        _message = 'Esta instalación no es compatible con parches parciales. Instala una vez la versión base compatible de La Sana Doctrina.';
      });
      return;
    }
    setState(() {
      _checking = true;
      _message = 'Comprobando parches parciales…';
      _available = false;
    });
    try {
      final status = await _updater.checkForUpdate();
      if (!mounted) return;
      switch (status) {
        case UpdateStatus.outdated:
          setState(() {
            _available = true;
            _message = 'Hay una actualización parcial disponible. Puedes descargarla ahora.';
          });
          break;
        case UpdateStatus.restartRequired:
          await _readPatchState();
          if (mounted) {
            setState(() {
              _restartRequired = true;
              _message = 'Hay un parche descargado y listo. Cierra completamente y vuelve a abrir la aplicación para aplicarlo.';
            });
          }
          break;
        case UpdateStatus.upToDate:
          setState(() {
            _message = 'La aplicación está actualizada. No hay parches parciales pendientes.';
          });
          break;
        case UpdateStatus.unavailable:
          setState(() {
            _message = 'El actualizador no está disponible en esta instalación. Instala una vez la versión base compatible.';
          });
          break;
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo comprobar el parche. Verifica tu conexión e inténtalo de nuevo.';
      });
      debugPrint('Error comprobando parche Shorebird: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _downloadPatch() async {
    if (_downloading || !_available) return;
    setState(() {
      _downloading = true;
      _message = 'Descargando y verificando la actualización parcial…';
    });
    try {
      await _updater.update();
      final current = await _updater.readCurrentPatch();
      final next = await _updater.readNextPatch();
      if (!mounted) return;
      setState(() {
        _currentPatch = current?.number;
        _available = false;
        _restartRequired = current?.number != next?.number;
        _message = _restartRequired
            ? 'Parche descargado correctamente. Cierra completamente y vuelve a abrir la aplicación para aplicar los cambios.'
            : 'La comprobación terminó. No hay un parche nuevo pendiente de reinicio.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'No se pudo descargar el parche. La aplicación conserva su versión actual; inténtalo de nuevo con conexión.';
      });
      debugPrint('Error descargando parche Shorebird: $error');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    final buttonLabel = _checking
        ? 'Comprobando…'
        : _downloading
            ? 'Descargando parche…'
            : _available
                ? 'Descargar actualización parcial'
                : _restartRequired
                    ? 'Comprobar estado del parche'
                    : 'Comprobar actualizaciones parciales';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.system_update_alt, color: navy, size: 27),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Parche parcial de código',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                if (_currentPatch != null)
                  Text(
                    'Parche $_currentPatch',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _message,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            if (_downloading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _checking || _downloading
                  ? null
                  : _available
                      ? _downloadPatch
                      : _checkPatch,
              icon: Icon(_available ? Icons.download : Icons.refresh),
              label: Text(buttonLabel),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
