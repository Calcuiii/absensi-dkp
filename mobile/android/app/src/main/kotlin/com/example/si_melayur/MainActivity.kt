package com.example.si_melayur

import android.location.Address
import android.location.Geocoder
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.Locale
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "si_melayur/office_address")
            .setMethodCallHandler { call, result ->
                if (call.method == "search") {
                    searchAddress(call.arguments as? String, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun searchAddress(address: String?, result: MethodChannel.Result) {
        val query = address?.trim()
        if (query.isNullOrEmpty() || query.length > 255 || !Geocoder.isPresent()) {
            result.error("ADDRESS_LOOKUP_UNAVAILABLE", null, null)
            return
        }

        fun complete(addresses: List<Address>) {
            val matches = addresses.filter { it.hasLatitude() && it.hasLongitude() }.map { entry ->
                mapOf(
                    "latitude" to entry.latitude,
                    "longitude" to entry.longitude,
                    "label" to if (entry.maxAddressLineIndex >= 0) entry.getAddressLine(0) else entry.featureName,
                )
            }
            runOnUiThread { result.success(matches) }
        }

        fun fail() = runOnUiThread { result.error("ADDRESS_LOOKUP_UNAVAILABLE", null, null) }

        val geocoder = Geocoder(applicationContext, Locale.forLanguageTag("id-ID"))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            geocoder.getFromLocationName(query, 5, object : Geocoder.GeocodeListener {
                override fun onGeocode(addresses: MutableList<Address>) = complete(addresses)

                override fun onError(errorMessage: String?) = fail()
            })
        } else {
            thread(name = "office-address-search") {
                try {
                    complete(geocoder.getFromLocationName(query, 5).orEmpty())
                } catch (_: IOException) {
                    fail()
                }
            }
        }
    }
}
