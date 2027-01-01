package dev.doyouhost.app_network

/** What the device says around an SSID read. */
data class Facts(
    val fineGranted: Boolean,
    val locationOn: Boolean,
    val backgroundGranted: Boolean,
    val appVisible: Boolean,
)

/** `WifiInfo.getSSID()` without its quotes; unquoted values are hex of a non-UTF-8 name. */
fun cleanSsid(raw: String?): String? {
    // `WifiManager.UNKNOWN_SSID`, which is API 30.
    if (raw == null || raw == "<unknown ssid>" || raw == "0x") return null
    val quoted = raw.length >= 2 && raw.startsWith('"') && raw.endsWith('"')
    return (if (quoted) raw.substring(1, raw.length - 1) else raw).ifEmpty { null }
}

/** A readable name wins; otherwise the facts say why there is none. */
fun wifiAnswer(raw: String?, facts: Facts): Map<String, String> {
    cleanSsid(raw)?.let { return mapOf("ssid" to it) }
    val reason = when {
        !facts.fineGranted -> "permission"
        !facts.locationOn -> "locationOff"
        !facts.appVisible && !facts.backgroundGranted -> "backgroundPermission"
        else -> "unavailable"
    }
    return mapOf("reason" to reason)
}

fun accessLevel(coarse: Boolean, fine: Boolean, background: Boolean): String = when {
    fine && background -> "always"
    fine -> "whileInUse"
    coarse -> "approximate"
    else -> "none"
}

/**
 * Android has no "permanently denied" query: it offers a rationale after the first refusal and
 * none after the one that ends the dialogs. A first dialog dismissed without a choice looks the
 * same as the latter.
 */
fun isBlocked(granted: Boolean, rationaleAfter: Boolean): Boolean = !granted && !rationaleAfter
