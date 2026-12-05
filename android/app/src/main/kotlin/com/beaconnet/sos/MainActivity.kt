package com.beaconnet.sos

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val locationChannel = "com.beaconnet.sos/location"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, locationChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentLocation" -> getCurrentLocation(result)
                    "openMap" -> openMap(call.argument<Double>("latitude"), call.argument<Double>("longitude"), result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun openMap(latitude: Double?, longitude: Double?, result: MethodChannel.Result) {
        if (latitude == null || longitude == null) {
            result.error("INVALID_COORDINATES", "Map coordinates are missing.", null)
            return
        }
        try {
            val uri = Uri.parse("geo:$latitude,$longitude?q=$latitude,$longitude")
            startActivity(Intent(Intent.ACTION_VIEW, uri))
            result.success(null)
        } catch (_: ActivityNotFoundException) {
            result.error("MAP_UNAVAILABLE", "No map app is installed.", null)
        }
    }

    @Suppress("MissingPermission", "DEPRECATION")
    private fun getCurrentLocation(result: MethodChannel.Result) {
        val hasFine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        val hasCoarse = checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        if (!hasFine && !hasCoarse) {
            result.error("LOCATION_PERMISSION", "Location permission is not granted.", null)
            return
        }

        val manager = getSystemService(LOCATION_SERVICE) as LocationManager
        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
        ).filter { provider ->
            try {
                manager.isProviderEnabled(provider)
            } catch (_: Exception) {
                false
            }
        }
        if (providers.isEmpty()) {
            result.error("LOCATION_DISABLED", "Turn on Location on the phone.", null)
            return
        }

        val handler = Handler(Looper.getMainLooper())
        var completed = false
        var remaining = providers.size
        var best: Location? = null
        lateinit var timeout: Runnable
        lateinit var listener: LocationListener

        fun finish() {
            if (completed) return
            completed = true
            handler.removeCallbacks(timeout)
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                manager.removeUpdates(listener)
            }
            val location = best
            if (location == null) {
                result.error("LOCATION_UNAVAILABLE", "Could not determine the current location.", null)
            } else {
                result.success(
                    mapOf(
                        "latitude" to location.latitude,
                        "longitude" to location.longitude,
                        "accuracy" to location.accuracy.toDouble(),
                    ),
                )
            }
        }

        fun accept(location: Location?) {
            if (completed) return
            if (location != null && (best == null || location.accuracy < best!!.accuracy)) {
                best = location
            }
            remaining -= 1
            if (best?.accuracy?.let { it <= 50f } == true || remaining <= 0) finish()
        }

        listener = object : LocationListener {
            override fun onLocationChanged(location: Location) = accept(location)
            override fun onProviderEnabled(provider: String) = Unit
            override fun onProviderDisabled(provider: String) = Unit
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit
        }
        timeout = Runnable { finish() }
        providers.forEach { provider ->
            try {
                val lastKnown = manager.getLastKnownLocation(provider)
                if (lastKnown != null && (best == null || lastKnown.accuracy < best!!.accuracy)) {
                    best = lastKnown
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    manager.getCurrentLocation(provider, null, mainExecutor) { location ->
                        accept(location)
                    }
                } else {
                    manager.requestSingleUpdate(provider, listener, Looper.getMainLooper())
                }
            } catch (_: SecurityException) {
                remaining -= 1
            } catch (_: IllegalArgumentException) {
                remaining -= 1
            }
        }
        if (remaining <= 0 || best?.accuracy?.let { it <= 50f } == true) {
            finish()
        } else {
            handler.postDelayed(timeout, 12_000)
        }
    }
}
