package com.example.puckarena

import android.content.Context
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.puckarena/device_info"
    private var multicastLock: WifiManager.MulticastLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Acquire MulticastLock so Android allows incoming UDP broadcast packets over Wi-Fi
        try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            if (wifiManager != null) {
                multicastLock = wifiManager.createMulticastLock("puckarena_multicast_lock")
                multicastLock?.setReferenceCounted(true)
                multicastLock?.acquire()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getRealDeviceName" -> {
                    val deviceName = getRealDeviceName()
                    result.success(deviceName)
                }
                "getGatewayIp" -> {
                    val gatewayIp = getGatewayIp()
                    result.success(gatewayIp)
                }
                "getPersistentDeviceId" -> {
                    val deviceId = getPersistentDeviceId()
                    result.success(deviceId)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getRealDeviceName(): String {
        try {
            var name: String? = null
            try {
                name = Settings.Global.getString(contentResolver, "device_name")
            } catch (_: Exception) {}

            if (name.isNullOrBlank()) {
                try {
                    name = Settings.Secure.getString(contentResolver, "bluetooth_name")
                } catch (_: Exception) {}
            }

            val manufacturer = Build.MANUFACTURER.replaceFirstChar { it.uppercase() }
            val model = Build.MODEL

            if (!name.isNullOrBlank() && !name.equals("Android", ignoreCase = true)) {
                return name
            }

            return if (model.startsWith(manufacturer, ignoreCase = true)) {
                model
            } else {
                "$manufacturer $model"
            }
        } catch (e: Exception) {
            return "${Build.MANUFACTURER} ${Build.MODEL}"
        }
    }

    private fun getGatewayIp(): String? {
        try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            val dhcp = wifiManager?.dhcpInfo
            if (dhcp != null && dhcp.gateway != 0) {
                val ip = dhcp.gateway
                return String.format(
                    "%d.%d.%d.%d",
                    ip and 0xff,
                    ip shr 8 and 0xff,
                    ip shr 16 and 0xff,
                    ip shr 24 and 0xff
                )
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return null
    }

    private fun getPersistentDeviceId(): String {
        try {
            val androidId = Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
            if (!androidId.isNullOrBlank() && androidId != "9774d56d682e549c") {
                return androidId
            }
        } catch (_: Exception) {}

        val pseudoId = "35" +
                (Build.BOARD.length % 10) +
                (Build.BRAND.length % 10) +
                (Build.DEVICE.length % 10) +
                (Build.MANUFACTURER.length % 10) +
                (Build.MODEL.length % 10) +
                (Build.PRODUCT.length % 10)
        return pseudoId
    }

    override fun onDestroy() {
        try {
            if (multicastLock?.isHeld == true) {
                multicastLock?.release()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        super.onDestroy()
    }
}
