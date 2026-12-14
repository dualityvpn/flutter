package app.duality.xray

/**
 * Pure, framework-free decision logic for the WiFi <-> cellular fast-reconnect guard.
 *
 * This class owns everything about *whether* and *when* to restart the tunnel stack on
 * an underlying-network change, with NO dependency on Android types (no
 * `ConnectivityManager`, `Network`, `Handler`, `Looper`, `HandlerThread`). The Android
 * adapter ([NetworkChangeMonitor]) maps `ConnectivityManager` callbacks into a plain
 * [PathSignature] and drives this decider; when the decider says "fire" the adapter
 * performs the actual restart.
 *
 * Responsibilities (all pure, all deterministic under an injected clock):
 *  - **signature diff**: only a meaningful path change is interesting,
 *  - **first-update swallow**: the first signature after registration is "current
 *    network", not a handover,
 *  - **debounce**: a burst of callbacks collapses into a single restart,
 *  - **rate-cap ring buffer + cooldown**: anti-loop safety valve.
 *
 * Threading: this class is NOT thread-safe. The adapter must call it from a single
 * serial thread (the existing `HandlerThread`), exactly as before.
 *
 * ### Usage contract (mirrors the old inline behavior 1:1)
 * The adapter calls [onPathUpdate] for every mapped callback. If it returns a
 * [Debounce] with a non-null [Debounce.fireAtMillis], the adapter (re)arms a single
 * delayed task for that deadline; a subsequent [onPathUpdate] cancels/replaces it. When
 * the delayed task elapses the adapter calls [onDebounceElapsed], and iff that returns
 * `true` it performs the restart.
 */
class NetworkChangeDecider(
    private val clock: () -> Long,
    private val config: Config = Config()
) {

    /** Tunables — identical values to the previous inline constants. */
    data class Config(
        /** Collapse the burst of callbacks a handover emits into a single restart. */
        val debounceMs: Long = 1_000L,
        /** Anti-loop safety valve: more than this many restarts inside the window backs off. */
        val rateCapMaxRestarts: Int = 3,
        val rateCapWindowMs: Long = 20_000L,
        val rateCapCooldownMs: Long = 30_000L
    )

    /**
     * A plain, comparable description of the active network path. Transport rank is
     * wired > wifi > cellular (lower = preferred) so a healthy WiFi isn't abandoned for
     * cellular unnecessarily. Two signatures are "the same path" iff they are `==`.
     *
     * @param status e.g. "satisfied" / "unsatisfied" — whether there is an active path.
     * @param transportRank rank of the best transport in use (0=wired,1=wifi,2=cellular,...).
     * @param transports the set of transports present, as a stable comma list ("wifi,cell,").
     * @param validated NET_CAPABILITY_VALIDATED
     * @param metered !NET_CAPABILITY_NOT_METERED
     * @param interfaceName link interface name (e.g. "wlan0", "rmnet0"), or "?" if unknown.
     */
    data class PathSignature(
        val status: String,
        val transportRank: Int,
        val transports: String,
        val validated: Boolean,
        val metered: Boolean,
        val interfaceName: String
    ) {
        companion object {
            /** Rank constants for [transportRank] (wired > wifi > cellular). */
            const val RANK_WIRED = 0
            const val RANK_WIFI = 1
            const val RANK_CELLULAR = 2
            const val RANK_OTHER = 3
            const val RANK_NONE = 9

            /** No active path. */
            val unsatisfied = PathSignature(
                status = "unsatisfied",
                transportRank = RANK_NONE,
                transports = "",
                validated = false,
                metered = false,
                interfaceName = "?"
            )
        }
    }

    /** Outcome of [onPathUpdate]. */
    data class Debounce(
        /** True iff this update was a meaningful change worth (re)arming the debounce for. */
        val meaningful: Boolean,
        /** Absolute clock time at which the adapter should invoke [onDebounceElapsed], or null. */
        val fireAtMillis: Long?
    ) {
        companion object {
            val ignore = Debounce(meaningful = false, fireAtMillis = null)
        }
    }

    // All state below is single-threaded (adapter's serial handler thread).
    private var didReceiveInitial = false
    private var currentSignature: PathSignature? = null
    private val restartTimestamps = ArrayDeque<Long>()
    private var cooldownUntil: Long = 0L

    /** For observability/tests: the last signature the decider settled on. */
    val lastSignature: PathSignature? get() = currentSignature

    /**
     * Reset all decision state. Called by the adapter's `start()` so a fresh monitoring
     * session behaves like a cold start (first update swallowed, empty rate-cap buffer).
     */
    fun reset() {
        didReceiveInitial = false
        currentSignature = null
        restartTimestamps.clear()
        cooldownUntil = 0L
    }

    /**
     * Feed one mapped path signature. Handles first-update swallow and signature diff,
     * and reports whether the adapter should (re)arm the debounce timer.
     *
     * The first ever call after [reset] records the signature and is swallowed. Later
     * calls with an unchanged signature are ignored. A changed signature asks the
     * adapter to (re)arm a debounce firing at `now + debounceMs`.
     */
    fun onPathUpdate(signature: PathSignature): Debounce {
        val hasMeaningfulChange = currentSignature != signature
        currentSignature = signature

        if (!didReceiveInitial) {
            didReceiveInitial = true
            return Debounce.ignore
        }

        if (!hasMeaningfulChange) return Debounce.ignore

        return Debounce(meaningful = true, fireAtMillis = clock() + config.debounceMs)
    }

    /**
     * Invoked by the adapter when the debounce timer elapses. Applies the rate-cap /
     * cooldown safety valve and returns `true` iff the adapter should perform a restart.
     *
     * A `true` result records the restart in the ring buffer. When the buffer is full
     * within the window, a cooldown is engaged and `false` is returned until it expires.
     */
    fun onDebounceElapsed(): Boolean {
        val now = clock()

        if (now < cooldownUntil) {
            return false
        }

        // Prune restarts older than the window.
        while (restartTimestamps.isNotEmpty() &&
            restartTimestamps.first() < now - config.rateCapWindowMs
        ) {
            restartTimestamps.removeFirst()
        }

        if (restartTimestamps.size >= config.rateCapMaxRestarts) {
            cooldownUntil = now + config.rateCapCooldownMs
            return false
        }

        restartTimestamps.addLast(now)
        return true
    }
}
