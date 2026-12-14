package app.duality.xray

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.net.Network
import android.net.VpnService
import android.os.Binder
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.util.Log
import androidx.core.app.ServiceCompat
import app.duality.DualityConfigStore
import app.duality.MainActivity
import libXray.DialerController
import libXray.LibXray
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.sync.Mutex
import org.json.JSONObject

/**
 * Refactored VPN service following SOLID principles.
 * Acts as a coordinator that delegates responsibilities to specialized managers.
 * Reduced from 2178 lines to ~300 lines by extracting single-responsibility classes.
 */
class DualityVpnService : VpnService() {
    
    companion object {
        private const val TAG = "DualityVpnService"
        const val ACTION_CONNECT = "app.duality.xray.ACTION_CONNECT"
        const val ACTION_DISCONNECT = "app.duality.xray.ACTION_DISCONNECT"
        // Broadcast within the app (setPackage) when the state of the tunnel changes.
        const val ACTION_VPN_STATE_CHANGED = "app.duality.VPN_STATE_CHANGED"
        const val EXTRA_CONFIG = "VPN_CONFIG"

        // Static reference to current service instance for status queries
        @Volatile
        private var currentInstance: DualityVpnService? = null

        // Xray and tun2socks are native and process-wide, so one lock for every service instance:
        // a destroyed instance's teardown and the next instance's start run one after the other.
        private val xrayMutex = Mutex()

        /**
         * Checks if VPN service is running
         */
        fun isServiceRunning(context: Context): Boolean {
            return try {
                val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                manager.getRunningServices(Integer.MAX_VALUE).any { service ->
                    DualityVpnService::class.java.name == service.service.className &&
                    service.process.startsWith(context.packageName) &&
                    service.foreground
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error checking service running state", e)
                false
            }
        }

        /**
         * Gets current VPN connection status from running service
         * Returns null if service is not running
         *
         * Simple logic: If service is running, VPN is connected
         * The service only runs when VPN is active (START_STICKY with stopSelf on disconnect)
         */
        fun getCurrentStatus(context: Context): String? {
            return if (isServiceRunning(context)) {
                // If we have currentInstance, get detailed status from lifecycle manager
                currentInstance?.lifecycleManager?.getCurrentStatus() ?: "connected"
            } else {
                null
            }
        }

        /**
         * Gets connection start time from running service instance
         * Returns 0 if service is not running or not connected
         * Only returns time for an actual active connection
         */
        fun getConnectionStartTime(context: Context): Long {
            return try {
                // Check if service is running
                if (!isServiceRunning(context)) {
                    return 0L
                }

                // Get connection time from in-memory service instance
                // If app restarts and currentInstance is null, return 0 (user should reconnect)
                val connectionTime = currentInstance?.lifecycleManager?.getConnectionStartTime() ?: 0L

                if (connectionTime > 0) {
                    // Verify status is actually connected
                    val status = currentInstance?.lifecycleManager?.getCurrentStatus()
                    if (status == "connected") {
                        return connectionTime
                    }
                }

                0L
            } catch (e: Exception) {
                Log.e(TAG, "Error getting connection start time", e)
                0L
            }
        }

        /**
         * Starts VPN connection with static method
         */
        fun startVpn(context: Context, config: String) {
            val intent = Intent(context, DualityVpnService::class.java).apply {
                action = ACTION_CONNECT
                putExtra(EXTRA_CONFIG, config)
            }
            context.startForegroundService(intent)
        }
        
        /**
         * Stops VPN connection with static method
         */
        fun stopVpn(context: Context) {
            val intent = Intent(context, DualityVpnService::class.java).apply {
                action = ACTION_DISCONNECT
            }
            context.startService(intent)
        }
    }
    
    // Specialized managers following Single Responsibility Principle
    private lateinit var lifecycleManager: ServiceLifecycleManager
    private lateinit var notificationHandler: NotificationHandler
    private lateinit var vpnInterfaceManager: VpnInterfaceManager
    private lateinit var xrayConfigBuilder: XrayConfigBuilder
    
    // Xray runtime management
    private var isXrayRunning = false

    // Service state
    private var lastValidConfig: String? = null
    private var serverHostname: String = "Unknown Server"

    // Network-change fast reconnect (WiFi <-> cellular). See NetworkChangeMonitor.
    private var networkChangeMonitor: NetworkChangeMonitor? = null
    // Parsed config kept so a network-change restart can rebuild the interface + xray
    // without re-plumbing through the Flutter layer.
    private var activeConfigJson: JSONObject? = null
    private var activeXrayConfig: JSONObject? = null
    // Coalesces overlapping restarts triggered by rapid path changes.
    @Volatile
    private var isRestarting = false
    
    inner class LocalBinder : Binder() {
        fun getService(): DualityVpnService = this@DualityVpnService
    }
    
    override fun onCreate() {
        super.onCreate()
        Log.i(TAG, "🚀 DualityVpnService.onCreate() called")
        try {
            currentInstance = this
            Log.d(TAG, "📝 currentInstance set")

            initializeManagers()
            Log.i(TAG, "✅ VPN service created successfully")
        } catch (e: Exception) {
            Log.e(TAG, "❌ CRITICAL: Failed to create VPN service - ${e::class.java.simpleName}: ${e.message}", e)
            e.printStackTrace()
            stopSelf()
        }
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.i(TAG, "DualityVpnService onStartCommand - ${intent?.action}")

        // CRITICAL: Start foreground IMMEDIATELY for ANY intent
        // This must be called within 5 seconds of startForegroundService()
        // Following Constantine's pattern from commit d72cbfe
        startForeground(NotificationHandler.NOTIFICATION_ID, notificationHandler.createNotification(false, serverHostname))

        when (intent?.action) {
            ACTION_CONNECT -> {
                val config = intent.getStringExtra(EXTRA_CONFIG)
                if (!config.isNullOrEmpty()) {
                    Log.i(TAG, "Connect action received")
                    startVpnConnection(config)
                } else {
                    Log.w(TAG, "Connect action received but no config provided")
                }
            }
            ACTION_DISCONNECT -> {
                Log.i(TAG, "Disconnect action received")
                stopVpnConnection()
            }
            "DISCONNECT" -> {
                Log.i(TAG, "Legacy disconnect action from notification")
                stopVpnConnection()
            }
            VpnService.SERVICE_INTERFACE -> {
                Log.i(TAG, "Started by the system (Always-on VPN)")
                startFromSystem()
            }
            else -> {
                Log.d(TAG, "Service started without specific action")
            }
        }

        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder {
        return LocalBinder()
    }
    
    override fun onRevoke() {
        Log.w(TAG, "VPN permission revoked by user or system")
        lifecycleManager.updateStatus("disconnected")
        stopVpnConnection()
        super.onRevoke()
    }
    
    override fun onDestroy() {
        Log.i(TAG, "VPN service destroying")
        currentInstance = null
        releaseNetworkChangeMonitor()
        // Off the main thread: stopTun2Socks blocks, and a new start of the service would wait behind it.
        lifecycleManager.getConnectionScope().launch {
            try {
                stopXrayRuntime()
                vpnInterfaceManager.closeInterface()
                lifecycleManager.destroy()
                Log.i(TAG, "VPN service destroyed successfully")
            } catch (e: Exception) {
                Log.e(TAG, "Error during service destruction", e)
            }
        }
        super.onDestroy()
    }
    
    /**
     * Initializes all specialized managers
     */
    private fun initializeManagers() {
        Log.d(TAG, "📦 Initializing managers...")

        try {
            // Initialize notification handler first
            Log.d(TAG, "  1️⃣ Creating NotificationHandler...")
            notificationHandler = NotificationHandler(this)
            Log.d(TAG, "  ✅ NotificationHandler created")

            Log.d(TAG, "  2️⃣ Creating VpnInterfaceManager...")
            vpnInterfaceManager = VpnInterfaceManager(this)
            Log.d(TAG, "  ✅ VpnInterfaceManager created")

            Log.d(TAG, "  3️⃣ Creating XrayConfigBuilder...")
            xrayConfigBuilder = XrayConfigBuilder()
            Log.d(TAG, "  ✅ XrayConfigBuilder created")

            // Initialize lifecycle manager with status update callback for notifications
            Log.d(TAG, "  4️⃣ Creating ServiceLifecycleManager...")
            lifecycleManager = ServiceLifecycleManager(this) { status ->
                updateServiceNotification(status)
            }
            Log.d(TAG, "  ✅ ServiceLifecycleManager created")

            Log.d(TAG, "  5️⃣ Initializing lifecycle manager...")
            lifecycleManager.initialize()
            Log.d(TAG, "  ✅ Lifecycle manager initialized")

            // Start foreground service
            Log.d(TAG, "  6️⃣ Starting foreground service...")
            startForegroundService()
            Log.d(TAG, "  ✅ Foreground service started")

            Log.i(TAG, "✅ All managers initialized successfully")
        } catch (e: Exception) {
            Log.e(TAG, "❌ FAILED during manager initialization: ${e::class.java.simpleName}: ${e.message}", e)
            throw e  // Re-throw to be caught by onCreate
        }
    }
    
    /**
     * Starts VPN connection with given configuration
     */
    private fun startVpnConnection(config: String) {
        lifecycleManager.getConnectionScope().launch {
            try {
                // Validate configuration
                if (!xrayConfigBuilder.validateConfig(config)) {
                    lifecycleManager.updateStatus("error")
                    return@launch
                }
                
                lifecycleManager.updateStatus("connecting")
                
                val configJson = JSONObject(config)
                val xrayConfig = xrayConfigBuilder.extractXrayConfig(configJson)
                serverHostname = xrayConfigBuilder.extractServerHostname(configJson)

                // Create VPN interface
                val vpnInterface = vpnInterfaceManager.createInterface(configJson)
                if (vpnInterface == null) {
                    Log.e(TAG, "Failed to create VPN interface")
                    lifecycleManager.updateStatus("error")
                    return@launch
                }

                // Detach the fd from the Java PFD before handing it to native Tun2Socks.
                // Native code takes ownership and will close it on shutdown — the Java
                // wrapper must not close it again or fdsan aborts the process (SIGABRT).
                val tunFd = vpnInterfaceManager.detachInterfaceFd()
                if (tunFd < 0) {
                    Log.e(TAG, "Failed to detach VPN interface fd")
                    lifecycleManager.updateStatus("error")
                    return@launch
                }

                // Start Xray runtime. Ownership of tunFd transfers to native only on
                // success — on failure or thrown exception we must close it ourselves.
                var ownershipTransferred = false
                try {
                    if (startXrayRuntime(xrayConfig, tunFd)) {
                        ownershipTransferred = true
                        lastValidConfig = config
                        // Keep parsed config for network-change restarts.
                        activeConfigJson = configJson
                        activeXrayConfig = xrayConfig
                        lifecycleManager.updateStatus("connected")
                        Log.i(TAG, "VPN connection established successfully")
                        // Start watching for WiFi<->cellular handovers now the stack is up.
                        startNetworkChangeMonitor()
                    } else {
                        lifecycleManager.updateStatus("error")
                        Log.e(TAG, "Failed to start Xray runtime")
                    }
                } finally {
                    if (!ownershipTransferred) {
                        closeDetachedFd(tunFd)
                    }
                }

            } catch (e: Exception) {
                Log.e(TAG, "Error during VPN connection", e)
                vpnInterfaceManager.closeInterface()
                lifecycleManager.updateStatus("error")
            }
        }
    }
    
    /**
     * The system starts the service without the app when Always-on VPN is on (at boot, or
     * when the user turns it on). The intent carries no config, so the service connects with
     * the last config the app saved (DualityConfigStore, the one the Quick Settings tile uses).
     * Without one it stops; with "Block connections without VPN" the system then keeps
     * blocking traffic until the user connects in the app.
     */
    private fun startFromSystem() {
        val status = lifecycleManager.getCurrentStatus()
        if (activeConfigJson != null || status == "connected" || status == "connecting") {
            Log.i(TAG, "Already connected or connecting ($status), nothing to start")
            return
        }
        DualityConfigStore.init(this)
        val lastConfig = DualityConfigStore.getLastConfig()
        if (lastConfig.isNullOrEmpty()) {
            Log.w(TAG, "No saved config, stopping until the user connects in the app")
            lifecycleManager.updateStatus("disconnected")
            ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
            stopSelf()
            return
        }
        startVpnConnection(lastConfig)
    }

    /**
     * Stops VPN connection
     */
    private fun stopVpnConnection() {
        lifecycleManager.getConnectionScope().launch {
            try {
                lifecycleManager.updateStatus("disconnecting")

                // Stop watching for network changes before tearing down so no restart
                // races the teardown.
                stopNetworkChangeMonitor()

                // Stop Xray runtime
                stopXrayRuntime()

                // Close VPN interface
                vpnInterfaceManager.closeInterface()

                activeConfigJson = null
                activeXrayConfig = null

                lifecycleManager.updateStatus("disconnected")
                Log.i(TAG, "VPN connection stopped successfully")

                // Stop foreground service and stop the service itself
                ServiceCompat.stopForeground(this@DualityVpnService, ServiceCompat.STOP_FOREGROUND_REMOVE)
                stopSelf()

            } catch (e: Exception) {
                Log.e(TAG, "Error during VPN disconnection", e)
                lifecycleManager.updateStatus("error")
            }
        }
    }
    
    /**
     * Starts Xray runtime with thread safety
     */
    private suspend fun startXrayRuntime(config: JSONObject, tunFd: Int): Boolean {
        return xrayMutex.withLock {
            try {
                if (isXrayRunning) {
                    Log.w(TAG, "Xray runtime already running")
                    return@withLock false
                }
                
                // Register socket protection - CRITICAL for VPN stability
                Log.i(TAG, "Registering socket protection...")
                val dialerController = object : DialerController {
                    override fun protectFd(fd: Long): Boolean {
                        return try {
                            // Protect socket through VPN service to prevent leaks
                            val protected = protect(fd.toInt())
                            Log.d(TAG, "Socket protection for fd $fd: $protected")
                            protected
                        } catch (e: Exception) {
                            Log.e(TAG, "Error protecting socket fd $fd: $e")
                            false
                        }
                    }
                }

                try {
                    LibXray.registerDialerController(dialerController)
                    Log.i(TAG, "Socket protection registered successfully")
                } catch (e: Exception) {
                    Log.e(TAG, "Failed to register dialer controller: ${e.message}")
                }
                
                // Save config to file for Xray core
                val configFile = getDir("xray", Context.MODE_PRIVATE).resolve("xray_config.json")
                configFile.writeText(config.toString())

                val geoFilesDir = getDir("geofiles", Context.MODE_PRIVATE).absolutePath

                Log.e(TAG, "Starting Xray core with config file: ${configFile.absolutePath}")
                Log.e(TAG, "Geo files directory: $geoFilesDir")
                Log.e(TAG, "Config file exists: ${configFile.exists()}")
                Log.e(TAG, "Config file size: ${configFile.length()} bytes")

                // Start Xray core using XrayNative wrapper (handles base64 encoding)
                Log.e(TAG, "Calling XrayNative.runXray...")
                val startTime = System.currentTimeMillis()
                val error = XrayNative.runXray(
                    geoFilesDir,
                    configFile.absolutePath,
                    50L * 1024 * 1024 // 50MB memory limit (unused in new API)
                )
                val duration = System.currentTimeMillis() - startTime
                Log.e(TAG, "XrayNative.runXray completed in ${duration}ms, error: '$error'")

                if (error != null) {
                    Log.e(TAG, "Failed to start Xray core: $error")
                    isXrayRunning = false
                    return@withLock false
                }
                
                Log.i(TAG, "Xray core started successfully")

                // Start Tun2Socks
                Log.i(TAG, "Starting Tun2Socks with proxy: socks5://127.0.0.1:10808")
                val tun2socksError = XrayNative.startTun2Socks(
                    mtu = 1500,
                    proxy = "socks5://127.0.0.1:10808",
                    device = "fd://$tunFd",
                    fd = tunFd.toLong()
                )

                if (tun2socksError != null) {
                    Log.e(TAG, "Failed to start Tun2Socks: $tun2socksError")
                    isXrayRunning = false
                } else {
                    isXrayRunning = true
                }

                if (isXrayRunning) {
                    Log.i(TAG, "Xray runtime started successfully (Core + Tun2Socks)")
                } else {
                    Log.e(TAG, "Failed to start Xray runtime")
                }
                
                isXrayRunning
            } catch (e: Exception) {
                Log.e(TAG, "Error starting Xray runtime", e)
                false
            }
        }
    }
    
    /**
     * Stops Xray runtime with thread safety
     */
    private suspend fun stopXrayRuntime() {
        xrayMutex.withLock {
            try {
                if (isXrayRunning) {
                    Log.i(TAG, "Stopping Tun2Socks...")
                    XrayNative.stopTun2Socks()

                    Log.i(TAG, "Stopping Xray core...")
                    XrayNative.stopXray()

                    isXrayRunning = false
                    Log.i(TAG, "Xray runtime stopped")
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error stopping Xray runtime", e)
            }
        }
    }

    // MARK: - Network-change fast reconnect (WiFi <-> cellular)

    /**
     * Starts observing underlying-network changes. On a meaningful handover the monitor
     * calls back (on its own serial thread) and we restart the stack on the connection
     * scope. Safe to call multiple times; a second call is a no-op inside the monitor.
     */
    private fun startNetworkChangeMonitor() {
        if (networkChangeMonitor == null) {
            networkChangeMonitor = NetworkChangeMonitor(applicationContext) { activeNetwork ->
                onNetworkChangeRestart(activeNetwork)
            }
        }
        networkChangeMonitor?.start()
    }

    private fun stopNetworkChangeMonitor() {
        networkChangeMonitor?.stop()
    }

    private fun releaseNetworkChangeMonitor() {
        networkChangeMonitor?.release()
        networkChangeMonitor = null
    }

    /**
     * Called from the monitor's serial thread when a debounced, rate-capped network
     * change is confirmed. Hops onto the connection scope and restarts the stack.
     */
    private fun onNetworkChangeRestart(activeNetwork: Network?) {
        // Set the guard synchronously here (this runs on the monitor's single serial
        // thread) so a second confirmed change can't dispatch a concurrent restart.
        if (isRestarting) {
            Log.d(TAG, "netpath: ignoring change — restart already in progress")
            return
        }
        isRestarting = true
        lifecycleManager.getConnectionScope().launch {
            restartStack(activeNetwork)
        }
    }

    /**
     * Hard stop -> re-create the VPN interface -> pin underlying network -> hard start,
     * reusing the exact existing start/stop paths (DRY). Stopping xray + tun2socks
     * immediately kills stale sockets bound to the dead interface (the whole point;
     * no TCP-timeout wait).
     *
     * Timings are logged under the "netswitch" tag for on-device measurement.
     */
    private suspend fun restartStack(activeNetwork: Network?) {
        // isRestarting was already set true by the caller (onNetworkChangeRestart).
        val xrayConfig = activeXrayConfig
        val configJson = activeConfigJson
        if (xrayConfig == null || configJson == null || !isXrayRunning) {
            Log.w(NetworkChangeMonitor.TAG, "netpath: restart aborted — no active config / not running")
            isRestarting = false
            return
        }

        val startTime = System.currentTimeMillis()
        try {
            // Reflect "reasserting" to listeners (tile / UI poll).
            lifecycleManager.updateStatus("connecting")

            // Stop the stack — kills stale sockets immediately.
            stopXrayRuntime()
            vpnInterfaceManager.closeInterface()
            val stopMs = System.currentTimeMillis() - startTime
            Log.i(NetworkChangeMonitor.TAG, "netpath: stack stopped (Δt ${stopMs} ms)")

            // Re-create the TUN interface (defensive; re-provides the fd for tun2socks).
            val vpnInterface = vpnInterfaceManager.createInterface(configJson)
            if (vpnInterface == null) {
                Log.e(NetworkChangeMonitor.TAG, "netpath: restart FAILED — could not recreate VPN interface")
                lifecycleManager.updateStatus("error")
                return
            }

            // Pin the tunnel to the new underlying network so xray dials out over it.
            if (activeNetwork != null) {
                try {
                    setUnderlyingNetworks(arrayOf(activeNetwork))
                    Log.i(NetworkChangeMonitor.TAG, "netpath: underlying network set to $activeNetwork")
                } catch (e: Exception) {
                    Log.w(NetworkChangeMonitor.TAG, "netpath: setUnderlyingNetworks failed", e)
                }
            }

            // Detach the fd before handing it to native — same fdsan-safe ownership
            // transfer as the initial connect. Otherwise the Java PFD would double-close
            // the fd native already owns and abort the process (SIGABRT) on the next
            // teardown.
            val tunFd = vpnInterfaceManager.detachInterfaceFd()
            if (tunFd < 0) {
                Log.e(NetworkChangeMonitor.TAG, "netpath: restart FAILED — could not detach VPN interface fd")
                lifecycleManager.updateStatus("error")
                return
            }

            // Restart the stack. Ownership of tunFd transfers to native only on success.
            var ownershipTransferred = false
            try {
                if (startXrayRuntime(xrayConfig, tunFd)) {
                    ownershipTransferred = true
                    lifecycleManager.updateStatus("connected")
                    val totalMs = System.currentTimeMillis() - startTime
                    Log.i(NetworkChangeMonitor.TAG, "netpath: stack restarted (total Δt ${totalMs} ms)")
                } else {
                    lifecycleManager.updateStatus("error")
                    Log.e(NetworkChangeMonitor.TAG, "netpath: restart FAILED — Xray did not start")
                }
            } finally {
                if (!ownershipTransferred) {
                    closeDetachedFd(tunFd)
                }
            }
        } catch (e: Exception) {
            Log.e(NetworkChangeMonitor.TAG, "netpath: restart FAILED — ${e.message}", e)
            lifecycleManager.updateStatus("error")
        } finally {
            isRestarting = false
        }
    }

    /**
     * Starts foreground service with notification
     */
    private fun startForegroundService() {
        try {
            Log.d(TAG, "Creating notification for foreground service...")
            val notification = notificationHandler.createNotification(
                lifecycleManager.getCurrentStatus() == "connected",
                serverHostname
            )
            Log.d(TAG, "Calling startForeground() with notification ID: ${NotificationHandler.NOTIFICATION_ID}")
            startForeground(NotificationHandler.NOTIFICATION_ID, notification)
            Log.i(TAG, "✅ Foreground service started successfully")
        } catch (e: SecurityException) {
            Log.e(TAG, "❌ SecurityException starting foreground service - Missing POST_NOTIFICATIONS permission?", e)
            throw e
        } catch (e: Exception) {
            Log.e(TAG, "❌ Failed to start foreground service: ${e::class.java.simpleName}: ${e.message}", e)
            throw e
        }
    }
    
    /**
     * Closes a raw fd that was previously detached from a ParcelFileDescriptor
     * but never handed off to native code. Wraps it back into a PFD via adoptFd
     * so the platform's fd tracker (fdsan) records the close correctly.
     */
    private fun closeDetachedFd(fd: Int) {
        if (fd < 0) return
        try {
            ParcelFileDescriptor.adoptFd(fd).close()
            Log.i(TAG, "Closed detached VPN fd $fd (native handoff failed)")
        } catch (e: Exception) {
            Log.w(TAG, "Failed to close detached VPN fd $fd", e)
        }
    }

    /**
     * Updates service notification based on status
     */
    private fun updateServiceNotification(status: String) {
        val isConnected = status == "connected"
        notificationHandler.updateNotification(isConnected, serverHostname)

        if (isConnected) {
            notificationHandler.markConnectionStart()
        } else if (status == "disconnected") {
            notificationHandler.clearConnectionStart()
        }
    }

}