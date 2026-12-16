package com.example.mydocs_app

import android.Manifest
import android.content.Context
import android.content.ContentValues
import android.content.pm.PackageManager
import android.content.Intent
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import android.net.Uri
import androidx.core.content.FileProvider
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "attendance/location"
    private var locationChannelResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app/export"
        ).setMethodCallHandler { call, result ->
            if (call.method == "saveExcel") {
                val fileName =
                    call.argument<String>("fileName") ?: "data.xlsx"
                val rawBytes = call.argument<Any>("bytes")
                val bytes = when (rawBytes) {
                    is ByteArray -> rawBytes
                    is Array<*> -> rawBytes
                        .mapNotNull { (it as? Number)?.toByte() }
                        .toByteArray()
                    is List<*> -> rawBytes
                        .mapNotNull { (it as? Number)?.toByte() }
                        .toByteArray()
                    else -> null
                }
                if (bytes == null) {
                    result.error(
                        "invalid_bytes",
                        "Data Excel kosong",
                        null
                    )
                    return@setMethodCallHandler
                }
                try {
                    val values = ContentValues().apply {
                        put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                        put(MediaStore.Downloads.MIME_TYPE,
                            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
                        put(MediaStore.Downloads.RELATIVE_PATH,
                            Environment.DIRECTORY_DOWNLOADS)
                        put(MediaStore.Downloads.IS_PENDING, 1)
                    }
                    val resolver = contentResolver
                    val uri = resolver.insert(
                        MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                        values
                    )
                    if (uri == null) {
                        result.error(
                            "save_failed",
                            "Tidak dapat membuat file di Downloads",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    resolver.openOutputStream(uri)?.use { stream ->
                        stream.write(bytes)
                    } ?: throw Exception("Tidak dapat membuka output file")
                    values.clear()
                    values.put(MediaStore.Downloads.IS_PENDING, 0)
                    resolver.update(uri, values, null, null)
                    result.success(
                        "${Environment.DIRECTORY_DOWNLOADS}/$fileName"
                    )
                } catch (e: Exception) {
                    result.error(
                        "save_failed",
                        e.message,
                        null
                    )
                }
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app/update"
        ).setMethodCallHandler { call, result ->
            if (call.method != "installApk") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val path = call.argument<String>("path")
            if (path.isNullOrBlank()) {
                result.error("invalid_path", "Jalur APK tidak tersedia", null)
                return@setMethodCallHandler
            }
            val apk = File(path)
            if (!apk.exists() || apk.length() == 0L) {
                result.error("missing_apk", "File APK tidak ditemukan", null)
                return@setMethodCallHandler
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    !packageManager.canRequestPackageInstalls()
                ) {
                    startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:$packageName")
                        )
                    )
                    result.success(false)
                    return@setMethodCallHandler
                }

                val apkUri = FileProvider.getUriForFile(
                    this,
                    "$packageName.fileprovider",
                    apk
                )
                val installIntent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(
                        apkUri,
                        "application/vnd.android.package-archive"
                    )
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(installIntent)
                result.success(true)
            } catch (e: Exception) {
                result.error("install_failed", e.message, null)
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isLocationEnabled" -> {
                    val manager =
                        getSystemService(Context.LOCATION_SERVICE) as LocationManager
                    result.success(manager.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                        manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER))
                }
                "permissionError" -> {
                    if (hasLocationPermission()) {
                        result.success(null)
                    } else {
                        locationChannelResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(
                                Manifest.permission.ACCESS_FINE_LOCATION,
                                Manifest.permission.ACCESS_COARSE_LOCATION
                            ),
                            4311
                        )
                    }
                }
                "getLocation" -> {
                    if (!hasLocationPermission()) {
                        result.error(
                            "permission",
                            "Izin lokasi belum diberikan",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    val manager =
                        getSystemSystemLocationManager()
                    var location: Location? = null
                    val providers = manager.getProviders(true)
                    for (provider in providers) {
                        val candidate =
                            try {
                                manager.getLastKnownLocation(provider)
                            } catch (_: Exception) {
                                null
                            }
                        if (candidate != null &&
                            (location == null ||
                                candidate.time > location!!.time)
                        ) {
                            location = candidate
                        }
                    }
                    if (location == null) {
                        result.error(
                            "location",
                            "Lokasi belum tersedia",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    val mocked = if (Build.VERSION.SDK_INT >= 31) {
                        location.isMock
                    } else {
                        try {
                            location.isFromMockProvider
                        } catch (_: Exception) {
                            false
                        }
                    }
                    result.success(
                        mapOf(
                            "latitude" to location.latitude,
                            "longitude" to location.longitude,
                            "mocked" to mocked
                        )
                    )
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getSystemSystemLocationManager(): LocationManager =
        getSystemService(Context.LOCATION_SERVICE) as LocationManager

    private fun hasLocationPermission(): Boolean =
        ActivityCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED ||
            ActivityCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_COARSE_LOCATION
            ) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4311) {
            val granted =
                grantResults.isNotEmpty() &&
                    grantResults.any { it == PackageManager.PERMISSION_GRANTED }
            locationChannelResult?.success(
                if (granted) null else "Izin lokasi ditolak"
            )
            locationChannelResult = null
        }
    }
}
