package dev.doyouhost.app_network

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.os.Handler
import io.flutter.plugin.common.EventChannel

// One switch raises several callbacks (Wi-Fi and default, lost and available):
// the first is told at once, because an address of the network just left must
// not be used for one more request, and the last once they have settled, because
// a read made at the first may still see the old network.
private const val SETTLE_MS = 300L

class NetworkChanges(private val context: Context, private val main: Handler) :
    EventChannel.StreamHandler {
    private val callbacks = mutableListOf<ConnectivityManager.NetworkCallback>()
    private var emit: Runnable? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        stop()
        val connectivity = context.getSystemService(ConnectivityManager::class.java) ?: return
        var settling = false
        val send = Runnable {
            settling = false
            events.success(null)
        }
        emit = send
        fun watch(register: (ConnectivityManager.NetworkCallback) -> Unit) {
            val callback = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) = changed()

                override fun onLost(network: Network) = changed()

                fun changed() {
                    main.post {
                        // Nothing after cancel, even for a callback already queued.
                        if (emit !== send) return@post
                        if (!settling) events.success(null)
                        settling = true
                        main.removeCallbacks(send)
                        main.postDelayed(send, SETTLE_MS)
                    }
                }
            }
            try {
                register(callback)
                callbacks.add(callback)
            } catch (_: RuntimeException) {
                // The per-app callback limit: no signal is better than a crash.
            }
        }
        watch { connectivity.registerNetworkCallback(wifiRequest(), it) }
        watch { connectivity.registerDefaultNetworkCallback(it) }
    }

    override fun onCancel(arguments: Any?) = stop()

    fun stop() {
        emit?.let(main::removeCallbacks)
        emit = null
        val connectivity = context.getSystemService(ConnectivityManager::class.java)
        callbacks.forEach { connectivity?.unregisterNetworkCallback(it) }
        callbacks.clear()
    }
}
