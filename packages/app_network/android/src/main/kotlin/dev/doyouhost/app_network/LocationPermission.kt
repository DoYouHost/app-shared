package dev.doyouhost.app_network

import android.Manifest.permission
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

private const val FOREGROUND = 0x6e01
private const val BACKGROUND = 0x6e02

class LocationPermission(private val context: Context) :
    PluginRegistry.RequestPermissionsResultListener {
    private var activity: Activity? = null

    fun attach(activity: Activity) {
        this.activity = activity
    }

    /** [recreating]: a rotation keeps the dialog up, so its answer is still to come. */
    fun detach(recreating: Boolean) {
        activity = null
        if (!recreating) finish()
    }

    private val prefs = context.getSharedPreferences("app_network", Context.MODE_PRIVATE)
    private val pending = mutableListOf<MethodChannel.Result>()
    private var pendingCode = 0

    fun status(): Map<String, Any> {
        val fine = context.granted(permission.ACCESS_FINE_LOCATION)
        val access = accessLevel(
            coarse = context.granted(permission.ACCESS_COARSE_LOCATION),
            fine = fine,
            background = context.backgroundGranted(),
        )
        val next = if (fine) BACKGROUND else FOREGROUND
        // A rationale means the dialog is back. Settings changed to "ask every time" give
        // none, which is why opening them forgets the flag.
        val blocked = prefs.getBoolean(key(next), false) && !rationale(next)
        return mapOf(
            "access" to access,
            "locationOn" to context.locationOn(),
            "canAskAgain" to (access != "always" && !blocked),
        )
    }

    fun request(result: MethodChannel.Result) =
        ask(FOREGROUND, result, permission.ACCESS_FINE_LOCATION, permission.ACCESS_COARSE_LOCATION)

    fun requestBackground(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 29 ||
            !context.granted(permission.ACCESS_FINE_LOCATION) ||
            context.backgroundGranted()
        ) {
            return result.success(status())
        }
        ask(BACKGROUND, result, permission.ACCESS_BACKGROUND_LOCATION)
    }

    private fun ask(code: Int, result: MethodChannel.Result, vararg names: String) {
        val current = activity
        // A double tap joins the dialog already up; the other step has to wait for it.
        if (current == null || (pending.isNotEmpty() && pendingCode != code)) {
            return result.success(status())
        }
        pending.add(result)
        if (pending.size > 1) return
        pendingCode = code
        current.requestPermissions(arrayOf(*names), code)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != FOREGROUND && requestCode != BACKGROUND) return false
        // Empty results mean the request was interrupted, not refused.
        if (grantResults.isNotEmpty()) {
            val name = permissionOf(requestCode)
            // An undeclared permission is refused the same way; that is the app's bug.
            if (declared(name)) {
                val blocked = isBlocked(context.granted(name), rationale(requestCode))
                prefs.edit().putBoolean(key(requestCode), blocked).apply()
            }
        }
        finish()
        return true
    }

    fun openAppSettings(): Boolean {
        prefs.edit().clear().apply()
        return open(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ),
        )
    }

    fun openLocationSettings(): Boolean = open(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))

    private fun open(intent: Intent): Boolean {
        val current = activity
        if (current == null) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            (current ?: context).startActivity(intent)
            true
        } catch (_: RuntimeException) {
            // No such screen (some watches), or a blocked background start.
            false
        }
    }

    private fun finish() {
        if (pending.isEmpty()) return
        val answer = status()
        val waiting = pending.toList()
        pending.clear()
        waiting.forEach { it.success(answer) }
    }

    private fun permissionOf(code: Int) =
        if (code == BACKGROUND) {
            permission.ACCESS_BACKGROUND_LOCATION
        } else {
            permission.ACCESS_FINE_LOCATION
        }

    private fun key(code: Int) = if (code == BACKGROUND) "blockedBackground" else "blocked"

    private fun rationale(code: Int): Boolean =
        activity?.shouldShowRequestPermissionRationale(permissionOf(code)) == true

    private fun declared(name: String): Boolean = context.packageManager
        .getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
        .requestedPermissions?.contains(name) == true
}
