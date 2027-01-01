package dev.doyouhost.app_network

import android.Manifest.permission
import android.app.ActivityManager
import android.content.Context
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.provider.Settings
import androidx.annotation.RequiresApi

private const val READ_TIMEOUT_MS = 2000L

fun Context.granted(name: String): Boolean =
    checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED

/** Below Android 10 there is no separate background permission. */
fun Context.backgroundGranted(): Boolean =
    Build.VERSION.SDK_INT < 29 || granted(permission.ACCESS_BACKGROUND_LOCATION)

fun Context.locationOn(): Boolean =
    if (Build.VERSION.SDK_INT >= 28) {
        getSystemService(LocationManager::class.java)?.isLocationEnabled == true
    } else {
        @Suppress("DEPRECATION")
        Settings.Secure.getInt(contentResolver, Settings.Secure.LOCATION_MODE, 0) != 0
    }

private fun appVisible(): Boolean {
    val state = ActivityManager.RunningAppProcessInfo()
    ActivityManager.getMyMemoryState(state)
    // A foreground service is not "visible" here: only type `location` gets the
    // name with a while-in-use grant, and then the read succeeds anyway.
    return state.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND ||
        state.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_VISIBLE
}

/** A VPN reports the transports under it too, so it is left out. */
@Suppress("DEPRECATION")
private fun ConnectivityManager.onWifi(): Boolean = allNetworks.any {
    val capabilities = getNetworkCapabilities(it)
    capabilities != null &&
        capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
        !capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
}

fun wifiRequest(): NetworkRequest =
    NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build()

/** Answers exactly once, on [main]. */
fun readWifi(context: Context, main: Handler, reply: (Map<String, String>) -> Unit) {
    val connectivity = context.getSystemService(ConnectivityManager::class.java)
        ?: return reply(mapOf("reason" to "unavailable"))
    fun answer(raw: String?) = reply(
        wifiAnswer(
            raw,
            Facts(
                fineGranted = context.granted(permission.ACCESS_FINE_LOCATION),
                locationOn = context.locationOn(),
                backgroundGranted = context.backgroundGranted(),
                appVisible = appVisible(),
            ),
        ),
    )
    try {
        if (!connectivity.onWifi()) return reply(mapOf("reason" to "notOnWifi"))
        if (Build.VERSION.SDK_INT >= 31) {
            readFromCallback(connectivity, main, ::answer)
        } else {
            @Suppress("DEPRECATION")
            answer(context.getSystemService(WifiManager::class.java)?.connectionInfo?.ssid)
        }
    } catch (_: RuntimeException) {
        // SecurityException, or the per-app limit of network callbacks.
        reply(mapOf("reason" to "unavailable"))
    }
}

/** Android 12+ puts the name only into callbacks that ask for location info. */
@RequiresApi(31)
private fun readFromCallback(
    connectivity: ConnectivityManager,
    main: Handler,
    answer: (String?) -> Unit,
) {
    var done = false
    var timeout: Runnable? = null
    val callback = object : ConnectivityManager.NetworkCallback(FLAG_INCLUDE_LOCATION_INFO) {
        fun finish(raw: String?) {
            if (done) return
            done = true
            timeout?.let(main::removeCallbacks)
            connectivity.unregisterNetworkCallback(this)
            answer(raw)
        }

        override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) {
            val raw = (capabilities.transportInfo as? WifiInfo)?.ssid
            main.post { finish(raw) }
        }
    }
    timeout = Runnable { callback.finish(null) }
    connectivity.registerNetworkCallback(wifiRequest(), callback)
    main.postDelayed(timeout, READ_TIMEOUT_MS)
}
