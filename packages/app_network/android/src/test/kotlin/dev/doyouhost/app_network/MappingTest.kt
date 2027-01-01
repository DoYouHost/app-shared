package dev.doyouhost.app_network

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

internal class MappingTest {
    private val all = Facts(
        fineGranted = true,
        locationOn = true,
        backgroundGranted = true,
        appVisible = true,
    )

    @Test
    fun quotesComeOffOnce() {
        assertEquals("Home", cleanSsid("\"Home\""))
        assertEquals("\"Home\"", cleanSsid("\"\"Home\"\""))
        assertEquals(" ", cleanSsid("\" \""))
    }

    @Test
    fun hexAndLoneQuoteStayAsTheyAre() {
        assertEquals("c3286f", cleanSsid("c3286f"))
        assertEquals("\"", cleanSsid("\""))
    }

    @Test
    fun noName() {
        for (raw in listOf(null, "", "\"\"", "0x", "<unknown ssid>")) assertNull(cleanSsid(raw))
        // A network really called that is quoted, so it stays a name.
        assertEquals("<unknown ssid>", cleanSsid("\"<unknown ssid>\""))
    }

    @Test
    fun readableNameWinsOverTheFacts() {
        val none = Facts(false, false, false, false)
        assertEquals(mapOf("ssid" to "Home"), wifiAnswer("\"Home\"", none))
    }

    @Test
    fun reasons() {
        fun reason(facts: Facts) = wifiAnswer("<unknown ssid>", facts)["reason"]
        assertEquals("permission", reason(all.copy(fineGranted = false, locationOn = false)))
        assertEquals("locationOff", reason(all.copy(locationOn = false, appVisible = false)))
        assertEquals(
            "backgroundPermission",
            reason(all.copy(backgroundGranted = false, appVisible = false)),
        )
        assertEquals("unavailable", reason(all.copy(backgroundGranted = false)))
        assertEquals("unavailable", reason(all.copy(appVisible = false)))
    }

    @Test
    fun accessLevels() {
        assertEquals("none", accessLevel(coarse = false, fine = false, background = true))
        assertEquals("approximate", accessLevel(coarse = true, fine = false, background = true))
        assertEquals("whileInUse", accessLevel(coarse = true, fine = true, background = false))
        assertEquals("always", accessLevel(coarse = true, fine = true, background = true))
    }

    @Test
    fun blockedOnceNoRationaleFollowsARefusal() {
        // The first refusal is followed by a rationale, the last one is not.
        assertFalse(isBlocked(granted = false, rationaleAfter = true))
        assertTrue(isBlocked(granted = false, rationaleAfter = false))
        assertFalse(isBlocked(granted = true, rationaleAfter = false))
    }
}
