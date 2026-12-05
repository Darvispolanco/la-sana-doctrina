package com.lasanadoctrina.la_sana_doctrina

import android.app.DownloadManager
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.database.Cursor
import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.lasanadoctrina/app_updates"
    private val notificationPermissionRequest = 7901

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enqueueDownload" -> {
                        val url = call.argument<String>("url")
                        val filename = call.argument<String>("filename")
                        if (url.isNullOrBlank() || filename.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "Falta la URL o el nombre del archivo.", null)
                            return@setMethodCallHandler
                        }
                        val uri = Uri.parse(url)
                        if (uri.scheme != "https" || uri.host != "github.com") {
                            result.error("INVALID_URL", "Solo se permiten descargas HTTPS desde GitHub.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            if (Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                            ) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    notificationPermissionRequest
                                )
                            }
                            val request = DownloadManager.Request(uri)
                                .setTitle("La Sana Doctrina")
                                .setDescription("Descargando actualización de la aplicación")
                                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE)
                                .setDestinationInExternalFilesDir(
                                    this,
                                    Environment.DIRECTORY_DOWNLOADS,
                                    filename
                                )
                                .setAllowedOverMetered(true)
                                .setAllowedOverRoaming(true)
                            result.success(manager.enqueue(request))
                        } catch (error: Exception) {
                            result.error("DOWNLOAD_START_FAILED", error.message, null)
                        }
                    }

                    "queryDownload" -> {
                        val id = call.argument<Number>("id")?.toLong()
                        if (id == null) {
                            result.error("INVALID_ARGUMENT", "Identificador de descarga no válido.", null)
                            return@setMethodCallHandler
                        }
                        queryDownload(manager, id, result)
                    }

                    "removeDownload" -> {
                        val id = call.argument<Number>("id")?.toLong()
                        if (id != null) manager.remove(id)
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun queryDownload(manager: DownloadManager, id: Long, result: MethodChannel.Result) {
        val cursor: Cursor? = manager.query(DownloadManager.Query().setFilterById(id))
        if (cursor == null) {
            result.success(mapOf("status" to "missing"))
            return
        }
        cursor.use {
            if (!it.moveToFirst()) {
                result.success(mapOf("status" to "missing"))
                return
            }
            val statusValue = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
            val status = when (statusValue) {
                DownloadManager.STATUS_PENDING -> "pending"
                DownloadManager.STATUS_RUNNING -> "running"
                DownloadManager.STATUS_PAUSED -> "paused"
                DownloadManager.STATUS_SUCCESSFUL -> "complete"
                DownloadManager.STATUS_FAILED -> "failed"
                else -> "unknown"
            }
            val downloaded = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
            val total = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
            val localUriIndex = it.getColumnIndex(DownloadManager.COLUMN_LOCAL_URI)
            val localUri = if (localUriIndex >= 0) it.getString(localUriIndex) else null
            val path = localUri?.let { value ->
                val parsed = Uri.parse(value)
                if (parsed.scheme == "file") parsed.path else null
            }
            val reasonIndex = it.getColumnIndex(DownloadManager.COLUMN_REASON)
            val reason = if (reasonIndex >= 0) it.getInt(reasonIndex) else 0
            result.success(
                mapOf(
                    "status" to status,
                    "bytesDownloaded" to downloaded,
                    "totalBytes" to total,
                    "path" to path,
                    "reason" to reason
                )
            )
        }
    }
}
