package app.duality.xray

import app.duality.xray.NetworkChangeDecider.PathSignature
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Fast, deterministic JUnit tests for the pure [NetworkChangeDecider] guard logic.
 *
 * Uses a fake, injected clock — no `Thread.sleep`, no real timers, no Android runtime.
 * Time is advanced explicitly so the debounce / rate-cap / cooldown windows are exercised
 * with exact edges (no flakiness).
 */
class NetworkChangeDeciderTest {

    /** Manually advanced monotonic-ish clock. */
    private class FakeClock(var now: Long = 1_000L) : () -> Long {
        override fun invoke(): Long = now
        fun advance(ms: Long) { now += ms }
    }

    private val wifi = PathSignature(
        status = "satisfied",
        transportRank = PathSignature.RANK_WIFI,
        transports = "wifi,",
        validated = true,
        metered = false,
        interfaceName = "wlan0"
    )

    private val cellular = PathSignature(
        status = "satisfied",
        transportRank = PathSignature.RANK_CELLULAR,
        transports = "cell,",
        validated = true,
        metered = true,
        interfaceName = "rmnet0"
    )

    private fun newDecider(clock: FakeClock) = NetworkChangeDecider(clock = clock)

    /** Drive one signature through the swallowed-first-update cold start. */
    private fun NetworkChangeDecider.primeWith(sig: PathSignature): NetworkChangeDecider {
        assertNull(onPathUpdate(sig).fireAtMillis) // first update swallowed
        return this
    }

    // (a) WiFi -> cellular is a meaningful change -> fires after debounce.
    @Test
    fun wifiToCellular_meaningfulChange_firesAfterDebounce() {
        val clock = FakeClock()
        val d = newDecider(clock).primeWith(wifi)

        val decision = d.onPathUpdate(cellular)
        assertTrue("wifi->cell must be meaningful", decision.meaningful)
        assertEquals(clock.now + 1_000L, decision.fireAtMillis)

        // Debounce elapses -> restart fires.
        clock.advance(1_000L)
        assertTrue("must fire after debounce window", d.onDebounceElapsed())
    }

    // (b) Duplicate WiFi churn (same signature) -> no fire.
    @Test
    fun duplicateWifiChurn_sameSignature_noFire() {
        val clock = FakeClock()
        val d = newDecider(clock).primeWith(wifi)

        repeat(5) {
            val decision = d.onPathUpdate(wifi)
            assertFalse("identical signature is not meaningful", decision.meaningful)
            assertNull(decision.fireAtMillis)
        }
    }

    // (c) First callback is swallowed (startup is not a handover).
    @Test
    fun firstCallback_isSwallowed() {
        val clock = FakeClock()
        val d = newDecider(clock)

        val first = d.onPathUpdate(wifi)
        assertFalse("first update must be swallowed", first.meaningful)
        assertNull(first.fireAtMillis)
        assertEquals(wifi, d.lastSignature)
    }

    // (d) Burst of 5 callbacks within 200ms -> exactly ONE fire after the debounce window.
    @Test
    fun burstWithinDebounce_collapsesToSingleFire() {
        val clock = FakeClock()
        val d = newDecider(clock).primeWith(wifi)

        // 5 alternating meaningful changes over ~200ms; the adapter re-arms the timer on
        // each, so only the last debounce deadline survives (older Runnables cancelled).
        var lastFireAt = 0L
        val sigs = listOf(cellular, wifi, cellular, wifi, cellular)
        for ((i, sig) in sigs.withIndex()) {
            clock.advance(40L) // 5 * 40ms = 200ms total
            val decision = d.onPathUpdate(sig)
            assertTrue("change #$i must be meaningful", decision.meaningful)
            lastFireAt = decision.fireAtMillis!!
        }

        // Simulate the single surviving debounce timer firing at its deadline.
        clock.now = lastFireAt
        assertTrue("exactly one restart after the burst", d.onDebounceElapsed())

        // No second restart is pending — nothing else to fire.
        // (Another elapsed with no new update would just re-check rate-cap; it won't be
        // scheduled by the adapter, but even if called it must not double-count here.)
    }

    // (e) Rate cap: 4 restarts within 20s -> 4th suppressed + cooldown engaged.
    @Test
    fun rateCap_fourthWithinWindow_suppressedAndCooldownEngaged() {
        val clock = FakeClock()
        val d = newDecider(clock).primeWith(wifi)

        // 3 allowed restarts spaced 1s apart (well inside the 20s window).
        for (i in 0 until 3) {
            d.onPathUpdate(if (i % 2 == 0) cellular else wifi)
            clock.advance(1_000L)
            assertTrue("restart ${i + 1} should fire", d.onDebounceElapsed())
        }

        // 4th within the window -> suppressed, cooldown engaged.
        d.onPathUpdate(wifi)
        assertFalse("4th restart within 20s must be suppressed", d.onDebounceElapsed())

        // Still in cooldown a moment later -> still suppressed.
        clock.advance(5_000L)
        d.onPathUpdate(cellular)
        assertFalse("still suppressed during cooldown", d.onDebounceElapsed())
    }

    // (f) After cooldown expires, fires again.
    @Test
    fun afterCooldownExpires_firesAgain() {
        val clock = FakeClock()
        val d = newDecider(clock).primeWith(wifi)

        for (i in 0 until 3) {
            d.onPathUpdate(if (i % 2 == 0) cellular else wifi)
            clock.advance(1_000L)
            assertTrue(d.onDebounceElapsed())
        }
        d.onPathUpdate(wifi)
        assertFalse("cap hit -> suppressed + 30s cooldown", d.onDebounceElapsed())

        // Advance past the 30s cooldown (measured from the suppression time).
        clock.advance(30_001L)
        d.onPathUpdate(cellular)
        assertTrue("after cooldown expires, restarts resume", d.onDebounceElapsed())
    }

    // (g) wired > wifi > cellular preference: with WiFi present, cellular-only churn that
    // doesn't change the chosen path produces no fire; a genuine transport change does.
    @Test
    fun transportPreference_wifiPresentDoesNotSwitchToCellular() {
        val clock = FakeClock()

        // A path where WiFi is the active/preferred transport (rank WIFI) is primed.
        val wifiActive = wifi.copy(transports = "wifi,cell,") // both present, WiFi chosen
        val d = newDecider(clock).primeWith(wifiActive)

        // The same preferred-WiFi path reported again (cellular still present in the set,
        // but WiFi still wins) -> identical signature -> no meaningful change -> no fire.
        val stillWifi = wifi.copy(transports = "wifi,cell,")
        val same = d.onPathUpdate(stillWifi)
        assertFalse("WiFi still preferred -> not a switch to cellular", same.meaningful)
        assertNull(same.fireAtMillis)
        assertEquals(PathSignature.RANK_WIFI, d.lastSignature!!.transportRank)

        // Now WiFi actually drops and cellular becomes the chosen transport -> meaningful.
        val switched = d.onPathUpdate(cellular)
        assertTrue("losing WiFi to cellular IS a meaningful switch", switched.meaningful)
        assertEquals(PathSignature.RANK_CELLULAR, d.lastSignature!!.transportRank)
    }
}
