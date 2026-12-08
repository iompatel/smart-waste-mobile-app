package com.example.smart_waste_mobile

import android.Manifest
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Looper
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val LOCATION_CHANNEL = "com.smartwaste/location"
        private const val FILES_CHANNEL = "com.smartwaste/files"
        private const val LOCATION_PERMISSION_REQUEST = 4102
    }

    private var pendingLocationResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentLocation" -> handleGetCurrentLocation(result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILES_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveDownload" -> {
                        val filename = call.argument<String>("filename") ?: "smartwaste-report.pdf"
                        val mimeType = call.argument<String>("mimeType") ?: "application/pdf"
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null) {
                            result.error("INVALID_ARGS", "Missing file bytes.", null)
                        } else {
                            try {
                                val savedPath = saveToDownloads(filename, mimeType, bytes)
                                result.success(savedPath)
                            } catch (e: Exception) {
                                result.error("SAVE_FAILED", e.message ?: "Failed to save file.", null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION)
        val coarse = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION)
        return fine == PackageManager.PERMISSION_GRANTED || coarse == PackageManager.PERMISSION_GRANTED
    }

    private fun handleGetCurrentLocation(result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            pendingLocationResult?.error("CANCELLED", "Superseded by a newer location request.", null)
            pendingLocationResult = result
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                ),
                LOCATION_PERMISSION_REQUEST,
            )
            return
        }
        resolveLocation(result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == LOCATION_PERMISSION_REQUEST) {
            val result = pendingLocationResult
            pendingLocationResult = null
            if (result != null) {
                if (hasLocationPermission()) {
                    resolveLocation(result)
                } else {
                    result.error("PERMISSION_DENIED", "Location permission is required for live GPS.", null)
                }
            }
        }
    }

    @Suppress("MissingPermission")
    private fun resolveLocation(result: MethodChannel.Result) {
        val manager = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            result.error("UNAVAILABLE", "Location service is unavailable.", null)
            return
        }

        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER,
        )

        var bestLast: Location? = null
        for (provider in providers) {
            if (!runCatching { manager.isProviderEnabled(provider) }.getOrDefault(false)) continue
            val candidate = runCatching { manager.getLastKnownLocation(provider) }.getOrNull() ?: continue
            if (bestLast == null || candidate.time > bestLast.time) {
                bestLast = candidate
            }
        }

        val ageMs = bestLast?.let { System.currentTimeMillis() - it.time } ?: Long.MAX_VALUE
        if (bestLast != null && ageMs < 45_000L) {
            result.success(locationToMap(bestLast))
            return
        }

        val activeProvider = when {
            runCatching { manager.isProviderEnabled(LocationManager.GPS_PROVIDER) }.getOrDefault(false) ->
                LocationManager.GPS_PROVIDER
            runCatching { manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER) }.getOrDefault(false) ->
                LocationManager.NETWORK_PROVIDER
            else -> null
        }

        if (activeProvider == null) {
            if (bestLast != null) {
                result.success(locationToMap(bestLast))
            } else {
                result.error("GPS_DISABLED", "Enable device GPS to share live route location.", null)
            }
            return
        }

        var completed = false
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (completed) return
                completed = true
                manager.removeUpdates(this)
                result.success(locationToMap(location))
            }

            @Deprecated("Deprecated in Java")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }

        try {
            manager.requestLocationUpdates(activeProvider, 0L, 0f, listener, Looper.getMainLooper())
            window?.decorView?.postDelayed({
                if (completed) return@postDelayed
                completed = true
                manager.removeUpdates(listener)
                if (bestLast != null) {
                    result.success(locationToMap(bestLast))
                } else {
                    result.error("TIMEOUT", "Timed out waiting for GPS fix.", null)
                }
            }, 6000L)
        } catch (e: Exception) {
            if (!completed) {
                completed = true
                if (bestLast != null) {
                    result.success(locationToMap(bestLast))
                } else {
                    result.error("GPS_ERROR", e.message ?: "Could not acquire location.", null)
                }
            }
        }
    }

    private fun locationToMap(location: Location): Map<String, Any?> {
        return mapOf(
            "latitude" to location.latitude,
            "longitude" to location.longitude,
            "accuracy" to location.accuracy.toDouble(),
            "heading" to if (location.hasBearing()) location.bearing.toDouble() else null,
            "speed" to if (location.hasSpeed()) location.speed.toDouble() else null,
            "sampledAt" to java.time.Instant.ofEpochMilli(location.time).toString(),
        )
    }

    private fun saveToDownloads(filename: String, mimeType: String, bytes: ByteArray): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, filename)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create download entry.")
            resolver.openOutputStream(uri)?.use { stream ->
                stream.write(bytes)
            } ?: throw IllegalStateException("Could not open download stream.")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return "Downloads/$filename"
        }

        val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        if (!dir.exists()) dir.mkdirs()
        val file = File(dir, filename)
        FileOutputStream(file).use { stream ->
            stream.write(bytes)
        }
        return file.absolutePath
    }
}
