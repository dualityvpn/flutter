package app.duality.xray

import android.content.Context
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Handler
import android.os.HandlerThread
import android.util.Log

/**
 * Watches for underlying-network changes (e.g. WiFi <-> cellular handover) while the
 * VPN is up, and asks the owner to restart the tunnel stack when the active transport
 * meaningfully changes.
 *
 * This is the Android equivalent of the iOS `NWPathMonitor`-based fast-reconnect
 * (Phase 1). Xray/tun2socks do not survive an interface change on their own, so on a
 * handover their sockets stay bound to the dead interface and traffic hangs until TCP
 * timeout. Detecting the change here and restarting immediately kills the stale sockets.
 *
 * Design mirrors the iOS implementation:
 *  - a `NetworkCallback` on a dedicated `HandlerThread` (serial),
 *  - a "path signature" (transport + capabilities + interface names) so only meaningful
 *    changes trigger work — no-op churn is dropped,
 *  - the very first callback after registration is swallowed (that's just "current
 *    network", not a handover),
 *  - a 1s debounce collapsing the burst a handover emits into one restart,
 *  - a restart-rate cap (anti-loop safety valve).
 *
 * All guard constants are named and grouped in [Config].
 *
 * Logs are tagged "netswitch" so they are trivially greppable in logcat:
 *   adb logcat -s netswitch
 */
class NetworkChangeMonitor(
    private val context: Context,
    /** Invoked on the monitor's serial handler thread when a restart should happen. */
    private val onMeaningfulNetworkChange: (activeNetwork: Network?) -> Unit
) {

    companion object {
        /** Shared log tag so the owning service can log under the same "netswitch" bucket. */
        internal const val TAG = "netswitch"
    }

    /**
     * Tunables — mirror the iOS `DualityVPNProvider.NetSwitch` constants. Kept as a
     * thin alias over [NetworkChangeDecider.Config] so the guard values live in exactly
     * one place (the pure decider) while preserving the public constant names.
     */
    object Config {
        private val defaults = NetworkChangeDecider.Config()
        /** Collapse the burst of callbacks a handover emits into a single restart. */
        val DEBOUNCE_MS = defaults.debounceMs
        /** Anti-loop safety valve: more than this many restarts inside the window backs off. */
        val RATE_CAP_MAX_RESTARTS = defaults.rateCapMaxRestarts
        val RATE_CAP_WINDOW_MS = defaults.rateCapWindowMs
        val RATE_CAP_COOLDOWN_MS = defaults.rateCapCooldownMs
    }

    private val connectivityManager: ConnectivityManager =
        context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

    private val handlerThread = HandlerThread("duality.vpn.netswitch").apply { start() }
    private val handler = Handler(handlerThread.looper)

    private var callback: ConnectivityManager.NetworkCallback? = null

    /**
     * Pure decision logic (signature diff, first-update swallow, debounce, rate-cap).
     * Only touched on `handler`'s thread. Uses the wall clock, same as the old inline
     * `System.currentTimeMillis()` calls.
     */
    private val decider = NetworkChangeDecider(clock = { System.currentTimeMillis() })

    // Only touched on `handler`'s thread.
    private var pendingRestart: Runnable? = null

    /** Latest known signatures per network, so we can recompute the active-path signature. */
    private val caps = HashMap<Network, NetworkCapabilities>()
    private val links = HashMap<Network, LinkProperties>()

    fun start() {
        if (callback != null) {
            Log.w(TAG, "netpath: monitor already started")
            return
        }
        decider.reset()

        // We only care about real internet transports the VPN can run over.
        val request = NetworkRequest.Builder()
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .addTransportType(NetworkCapabilities.TRANSPORT_CELLULAR)
            .addTransportType(NetworkCapabilities.TRANSPORT_ETHERNET)
            .build()

        // NetworkCallback methods may be delivered on an arbitrary binder thread. We
        // marshal every event onto our single serial `handler` thread, so all state
        // (signature, debounce, rate-cap, caps/links maps) is touched from one thread
        // only. We intentionally do NOT use the Handler overload of
        // registerNetworkCallback because it requires API 26 and minSdk here is 24.
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                handler.post { onPathEvent("onAvailable", network) }
            }

            override fun onLost(network: Network) {
                handler.post {
                    caps.remove(network)
                    links.remove(network)
                    onPathEvent("onLost", network)
                }
            }

            override fun onCapabilitiesChanged(network: Network, networkCapabilities: NetworkCapabilities) {
                handler.post {
                    caps[network] = networkCapabilities
                    onPathEvent("onCapabilitiesChanged", network)
                }
            }

            override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
                handler.post {
                    links[network] = linkProperties
                    onPathEvent("onLinkPropertiesChanged", network)
                }
            }
        }
        callback = cb

        connectivityManager.registerNetworkCallback(request, cb)
        Log.i(TAG, "netpath: monitor started")
    }

    fun stop() {
        val cb = callback
        callback = null
        if (cb != null) {
            try {
                connectivityManager.unregisterNetworkCallback(cb)
            } catch (e: Exception) {
                Log.w(TAG, "netpath: error unregistering callback", e)
            }
        }
        // Cancel any pending restart so nothing fires after stop.
        pendingRestart?.let { handler.removeCallbacks(it) }
        pendingRestart = null
        caps.clear()
        links.clear()
        Log.i(TAG, "netpath: monitor stopped")
    }

    /** Frees the handler thread. Call from the owner's onDestroy after [stop]. */
    fun release() {
        stop()
        handlerThread.quitSafely()
    }

    /** Runs on the handler thread. */
    private fun onPathEvent(reason: String, network: Network) {
        val activeNetwork = connectivityManager.activeNetwork
        val signature = pathSignature(activeNetwork)
        val previous = decider.lastSignature

        val decision = decider.onPathUpdate(signature)

        if (previous == null && !decision.meaningful && decider.lastSignature == signature) {
            // First event after (re)start — swallowed by the decider.
            Log.i(TAG, "netpath: initial path $signature")
            return
        }

        if (!decision.meaningful) return

        Log.i(TAG, "netpath: change detected ($reason) ${previous ?: "nil"} -> $signature")
        scheduleRestart()
    }

    /**
     * Debounce with a cancellable Runnable so a burst of callbacks (incl. the
     * lost->available blip during a handover) collapses into a single restart. The
     * rate-cap / cooldown decision is delegated to [NetworkChangeDecider].
     */
    private fun scheduleRestart() {
        pendingRestart?.let { handler.removeCallbacks(it) }

        val work = Runnable {
            pendingRestart = null

            if (!decider.onDebounceElapsed()) {
                Log.w(TAG, "netpath: rate-cap backoff — skipping restart (cooldown/limit)")
                return@Runnable
            }

            Log.i(TAG, "netpath: debounced, restarting")
            onMeaningfulNetworkChange(connectivityManager.activeNetwork)
        }
        pendingRestart = work
        handler.postDelayed(work, Config.DEBOUNCE_MS)
    }

    /**
     * A compact, comparable description of the active path, mapped into a framework-free
     * [NetworkChangeDecider.PathSignature] for the pure decider. Transports are ranked
     * wired > wifi > cellular so a healthy WiFi isn't abandoned for cellular
     * unnecessarily (matching the iOS signature ordering).
     */
    private fun pathSignature(activeNetwork: Network?): NetworkChangeDecider.PathSignature {
        if (activeNetwork == null) return NetworkChangeDecider.PathSignature.unsatisfied

        val nc = caps[activeNetwork] ?: connectivityManager.getNetworkCapabilities(activeNetwork)
        val lp = links[activeNetwork] ?: connectivityManager.getLinkProperties(activeNetwork)

        if (nc == null) {
            return NetworkChangeDecider.PathSignature.unsatisfied.copy(
                interfaceName = "net=${activeNetwork}"
            )
        }

        val transports = buildString {
            if (nc.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) append("wired,")
            if (nc.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) append("wifi,")
            if (nc.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) append("cell,")
            if (nc.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) append("vpn,")
        }
        val rank = when {
            nc.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) ->
                NetworkChangeDecider.PathSignature.RANK_WIRED
            nc.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ->
                NetworkChangeDecider.PathSignature.RANK_WIFI
            nc.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ->
                NetworkChangeDecider.PathSignature.RANK_CELLULAR
            else -> NetworkChangeDecider.PathSignature.RANK_OTHER
        }
        val validated = nc.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        val notMetered = nc.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
        // Keep the network id in the interface field so distinct Networks with otherwise
        // identical capabilities still compare as different paths (unchanged behavior).
        val iface = "${lp?.interfaceName ?: "?"} net=${activeNetwork}"

        return NetworkChangeDecider.PathSignature(
            status = "satisfied",
            transportRank = rank,
            transports = transports,
            validated = validated,
            metered = !notMetered,
            interfaceName = iface
        )
    }
}
