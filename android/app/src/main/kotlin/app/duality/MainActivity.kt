package app.duality

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import app.duality.billing.BillingLaunchGuard
import app.duality.xray.DualityVpnService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Open: the manifest declares the launcher activity as a subclass of this one named after the
// application id, generated at build time (android/app/build.gradle.kts, "Components named after
// the application id"). Start it with launchIntent, not with an Intent of this class.
open class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.duality.vpn/tunnel"
    private val LOGGING_CHANNEL = "com.duality.vpn/logging"
    private val VPN_REQUEST_CODE = 100
    private val TAG = "MainActivity"


    companion object {
        /** The intent that opens the app: its launcher activity. */
        fun launchIntent(context: Context): Intent =
            requireNotNull(context.packageManager.getLaunchIntentForPackage(context.packageName)) {
                "the app declares no launcher activity"
            }

        @Volatile
        private var loggingChannelInstance: MethodChannel? = null

        // Cache connection time from service broadcasts (cross-process communication)
        @Volatile
        private var cachedConnectionStartTime: Long = 0L

        fun sendLogToFlutter(component: String, level: String, message: String) {
            loggingChannelInstance?.invokeMethod("onVpnLog", mapOf(
                "component" to component,
                "level" to level,
                "message" to message
            ))
        }
    }

    private var pendingResult: MethodChannel.Result? = null
    private var pendingConfig: String? = null

    // Method channels for communication with Flutter
    private var statusMethodChannel: MethodChannel? = null
    private var loggingMethodChannel: MethodChannel? = null

    // Broadcast receiver for VPN state updates from service process
    private val vpnStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == DualityVpnService.ACTION_VPN_STATE_CHANGED) {
                val connectionTime = intent.getLongExtra("connectionStartTime", 0L)
                cachedConnectionStartTime = connectionTime
                Log.d(TAG, "📡 Received VPN broadcast - connectionTime: $connectionTime")
                forwardBroadcastStatus(intent)
            }
        }
    }

    /**
     * Passes the status from a service broadcast on to Flutter.
     * The broadcast is the only signal that reports the real connected state,
     * polling only sees that the service process is running.
     */
    private fun forwardBroadcastStatus(intent: Intent) {
        val status = intent.getStringExtra("status") ?: return
        notifyFlutterStatusChange(status)
    }

    /**
     * Gets real VPN status by checking if service is actually running
     * This is the single source of truth - no SharedPreferences
     */
    private fun getRealVpnStatus(): String {
        return try {
            val status = DualityVpnService.getCurrentStatus(this)
            val realStatus = status ?: VpnStatus.DISCONNECTED.value

            Log.i(TAG, "📊 Real VPN status: $realStatus (service running: ${status != null})")
            realStatus
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error getting VPN status: ${e.message}")
            VpnStatus.DISCONNECTED.value
        }
    }

    /**
     * Notifies Flutter about status change via MethodChannel
     * Includes connection start time for timer persistence
     */
    private fun notifyFlutterStatusChange(status: String) {
        Handler(Looper.getMainLooper()).post {
            try {
                // Get connection start time from SharedPreferences (persisted by ServiceLifecycleManager)
                val connectionStartTime = getConnectionStartTime()

                statusMethodChannel?.invokeMethod("onStatusChanged", mapOf(
                    "status" to status,
                    "connectionStartTime" to connectionStartTime
                ))
                Log.i(TAG, "📤 Sent status to Flutter: $status (connectionStartTime: $connectionStartTime)")
            } catch (e: Exception) {
                Log.e(TAG, "❌ Failed to send status to Flutter: ${e.message}")
            }
        }
    }

    /**
     * Gets connection start time from cached broadcast value
     * Returns 0 if service is not running (never returns stale data)
     */
    private fun getConnectionStartTime(): Long {
        return try {
            // Check if service is running - if not, return 0
            if (!DualityVpnService.isServiceRunning(this)) {
                cachedConnectionStartTime = 0L
                return 0L
            }

            // Return cached value from broadcast (updated by service via IPC)
            Log.d(TAG, "📊 Retrieved cached connection start time: $cachedConnectionStartTime")
            cachedConnectionStartTime
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error getting connection start time: ${e.message}")
            0L
        }
    }


    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BillingLaunchGuard.install(application)
        DualityConfigStore.init(this)
        copyGeoFilesFromAssets()


        // Store method channel references for status updates and logging
        statusMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        loggingMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOGGING_CHANNEL)

        // Store static reference for VPN service to use for logging
        loggingChannelInstance = loggingMethodChannel

        // Register broadcast receiver for VPN state changes from service process
        val filter = IntentFilter(DualityVpnService.ACTION_VPN_STATE_CHANGED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(vpnStateReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(vpnStateReceiver, filter)
        }
        Log.i(TAG, "📡 VPN state broadcast receiver registered")

        // Check real VPN status on app startup and notify Flutter
        Handler(Looper.getMainLooper()).postDelayed({
            val currentStatus = getRealVpnStatus()
            notifyFlutterStatusChange(currentStatus)
            Log.i(TAG, "🔄 Initial VPN status check complete: $currentStatus")
        }, 300) // Small delay to ensure Flutter is ready
        
        statusMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "connect" -> {
                    val config = call.argument<String>("config") ?: ""
                    startVpn(config, result)
                }

                "disconnect" -> {
                    stopVpn(result)
                }

                "getStatus" -> {
                    val currentStatus = getRealVpnStatus()
                    result.success(currentStatus)
                }

                "forceStatusUpdate" -> {
                    Log.i(TAG, "🔄 Force status update requested")
                    val currentStatus = getRealVpnStatus()
                    notifyFlutterStatusChange(currentStatus)
                    result.success(currentStatus)
                }

                "getConnectionStartTime" -> {
                    Log.i(TAG, "🕐 Connection start time requested")
                    val startTime = getConnectionStartTime()
                    result.success(startTime)
                }

                "clearLastConfig" -> {
                    DualityConfigStore.clearConfig()
                    result.success(null)
                }

                "openVpnSettings" -> {
                    openVpnSettings(result)
                }

                "isInstalledFromApk" -> {
                    val isApk = isInstalledFromApk(this)
                    Log.i(TAG, "📦 Is APK installation: $isApk")
                    result.success(isApk)
                }
            }
        }
    }

    private fun startVpn(config: String, result: MethodChannel.Result) {
        try {
            if (config.isEmpty()) {
                result.error("INVALID_CONFIG", "VPN config cannot be empty", null)
                return
            }

            // Extract the actual Xray config from nested Flutter structure
            val actualConfig = try {
                val wrapperJson = org.json.JSONObject(config)
                Log.i(TAG, "📦 Config received from Flutter - keys: ${wrapperJson.keys().asSequence().toList()}")

                // Check for outbound_settings key
                if (wrapperJson.has("outbound_settings")) {
                    val outboundSettings = wrapperJson.getJSONObject("outbound_settings")
                    Log.i(TAG, "📦 Found outbound_settings - keys: ${outboundSettings.keys().asSequence().toList()}")

                    // Check if outbound_settings has "config" key
                    if (outboundSettings.has("config")) {
                        val configStr = outboundSettings.getString("config")
                        Log.i(TAG, "📦 Found config string, length: ${configStr.length}")

                        // Parse the config string to check for "data" wrapper
                        try {
                            val configJson = org.json.JSONObject(configStr)
                            Log.i(TAG, "📦 Parsed config - keys: ${configJson.keys().asSequence().toList()}")

                            // Check if there's a "data" wrapper with actual Xray config
                            if (configJson.has("data")) {
                                val dataConfig = configJson.getJSONObject("data")
                                Log.i(TAG, "✅ Found data object - keys: ${dataConfig.keys().asSequence().toList()}")
                                dataConfig.toString()
                            } else {
                                // No data wrapper, use config as-is
                                Log.i(TAG, "✅ Using config without data wrapper")
                                configStr
                            }
                        } catch (e: Exception) {
                            // Config string is not JSON, use as-is
                            Log.i(TAG, "✅ Config is not JSON, using as-is")
                            configStr
                        }
                    } else {
                        // No config key, use outbound_settings as-is
                        Log.i(TAG, "✅ Using outbound_settings directly")
                        outboundSettings.toString()
                    }
                } else {
                    Log.i(TAG, "📦 No outbound_settings key, using config as-is")
                    config
                }
            } catch (e: Exception) {
                Log.w(TAG, "⚠️ Failed to parse config: ${e.message}")
                Log.w(TAG, "⚠️ Using config as-is")
                config
            }
            
            Log.i(TAG, "🚀 Starting VPN with config length: ${actualConfig.length}")
            Log.e(TAG, "🔧 Config first 500 chars: ${actualConfig.take(500)}")
            Log.e(TAG, "🔧 Config keys: ${try { org.json.JSONObject(actualConfig).keys().asSequence().toList() } catch(e: Exception) { "parse_error: $e" }}")

            // REMOVED: Battery optimization request moved out of critical path
            // Battery exemption dialog was blocking VPN connection flow causing endless loading
            // VPN service has protected status and rarely gets killed even without explicit exemption
            // requestBatteryOptimizationExemption()

            // Check VPN permission
            val vpnIntent = VpnService.prepare(this)
            if (vpnIntent != null) {
                Log.w(TAG, "VPN permission required - requesting permission")
                pendingResult = result
                pendingConfig = config
                startActivityForResult(vpnIntent, VPN_REQUEST_CODE)
                return
            }
            
            // Start VPN service
            DualityConfigStore.saveLastConfig(actualConfig)
            DualityVpnService.startVpn(this, actualConfig)
            Log.i(TAG, "✅ VPN service start requested")

            // Wait for service to initialize before polling
            // Service needs ~1000ms to onCreate() -> initialize managers -> startForeground() -> connect
            Handler(Looper.getMainLooper()).postDelayed({
                Log.i(TAG, "📊 Starting status polling...")
                pollVpnStatus(result, maxAttempts = 12, delayMs = 400)
            }, 1500) // Wait 1.5s for service initialization
            
        } catch (e: Exception) {
            Log.e(TAG, "Error starting VPN: ${e.message}", e)
            result.error("VPN_START_ERROR", "Failed to start VPN: ${e.message}", null)
        }
    }
    
    /**
     * Opens the system VPN settings, where the user turns on Always-on VPN and
     * "Block connections without VPN": the kill switch on Android is a system setting.
     */
    private fun openVpnSettings(result: MethodChannel.Result) {
        try {
            startActivity(Intent(Settings.ACTION_VPN_SETTINGS))
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            Log.e(TAG, "No system VPN settings screen: ${e.message}")
            result.error("VPN_SETTINGS_UNAVAILABLE", "No system VPN settings screen", null)
        }
    }

    private fun stopVpn(result: MethodChannel.Result) {
        try {
            Log.i(TAG, "🛑 Stopping VPN service")

            // Stop VPN service
            DualityVpnService.stopVpn(this)

            // Poll for status updates since MethodChannel doesn't work across processes
            Handler(Looper.getMainLooper()).post {
                pollVpnStatus(result, maxAttempts = 10, delayMs = 300)
            }

            Log.i(TAG, "✅ VPN service stop requested - polling for status")

        } catch (e: Exception) {
            Log.e(TAG, "Error stopping VPN: ${e.message}", e)
            result.error("VPN_STOP_ERROR", "Failed to stop VPN: ${e.message}", null)
        }
    }

    /**
     * Polls VPN status and completes the result when status is stable
     * Used because MethodChannel doesn't work across process boundaries
     */
    private fun pollVpnStatus(result: MethodChannel.Result, maxAttempts: Int, delayMs: Long, attempt: Int = 0) {
        val currentStatus = getRealVpnStatus()
        notifyFlutterStatusChange(currentStatus)

        // Check if timeout reached
        if (attempt >= maxAttempts) {
            Log.w(TAG, "⚠️ Status polling timeout after $maxAttempts attempts, final status: $currentStatus")
            result.success(currentStatus)
            return
        }

        // Check if we've reached a stable state
        when (currentStatus) {
            VpnStatus.CONNECTED.value -> {
                Log.i(TAG, "✅ VPN connected (attempt $attempt)")
                result.success(currentStatus)
            }
            VpnStatus.DISCONNECTED.value -> {
                // Service needs more time on first 6 attempts
                if (attempt < 6) {
                    Log.d(TAG, "🔄 Waiting for service (attempt $attempt)...")
                    scheduleNextPoll(result, maxAttempts, delayMs, attempt)
                } else {
                    Log.w(TAG, "⚠️ Connection failed after $attempt attempts")
                    result.success(currentStatus)
                }
            }
            VpnStatus.ERROR.value -> {
                Log.e(TAG, "❌ VPN error state")
                result.error("VPN_ERROR", "VPN connection failed", null)
            }
            else -> {
                // Connecting/disconnecting state
                Log.d(TAG, "🔄 Status: $currentStatus (attempt $attempt)")
                scheduleNextPoll(result, maxAttempts, delayMs, attempt)
            }
        }
    }

    private fun scheduleNextPoll(result: MethodChannel.Result, maxAttempts: Int, delayMs: Long, attempt: Int) {
        Handler(Looper.getMainLooper()).postDelayed({
            pollVpnStatus(result, maxAttempts, delayMs, attempt + 1)
        }, delayMs)
    }
    

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == VPN_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK) {
                Log.i(TAG, "VPN permission granted")
                // Retry the VPN connection with the pending config
                val config = pendingConfig
                val result = pendingResult
                if (config != null && result != null) {
                    Log.d(TAG, "Retrying VPN connection after permission granted")
                    startVpn(config, result)
                } else {
                    Log.w(TAG, "VPN permission granted but no pending request found (config=$config, result=$result)")
                }
            } else {
                Log.w(TAG, "VPN permission denied")
                pendingResult?.error("VPN_PERMISSION_DENIED", "User denied VPN permission", null)
            }

            // Clear pending requests
            pendingResult = null
            pendingConfig = null
        }
    }
    
    override fun onDestroy() {
        Log.d(TAG, "MainActivity onDestroy - cleaning up resources")

        // Clear static channel reference
        loggingChannelInstance = null

        // Clear pending requests
        pendingResult = null
        pendingConfig = null

        super.onDestroy()
        Log.i(TAG, "✅ MainActivity destroyed - VPN service continues running independently")
    }
    
    /**
     * Copies geo files from assets to app directory for Xray core
     */
    private fun copyGeoFilesFromAssets() {
        try {
            val geoDir = getDir("geofiles", Context.MODE_PRIVATE)
            val geoFiles = listOf("geoip.dat", "geosite.dat")

            for (geoFile in geoFiles) {
                val destFile = java.io.File(geoDir, geoFile)

                // Only copy if file doesn't exist or is empty
                if (!destFile.exists() || destFile.length() == 0L) {
                    Log.i(TAG, "📥 Copying $geoFile from assets...")

                    try {
                        assets.open("geo/$geoFile").use { input ->
                            destFile.outputStream().use { output ->
                                input.copyTo(output)
                            }
                        }

                        Log.i(TAG, "✅ Copied $geoFile (${destFile.length() / 1024}KB)")
                    } catch (e: Exception) {
                        Log.e(TAG, "❌ Failed to copy $geoFile from assets: ${e.message}")
                    }
                } else {
                    Log.d(TAG, "✓ $geoFile already exists (${destFile.length() / 1024}KB)")
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "❌ Error setting up geo files: ${e.message}")
        }
    }

    /**
     * Request battery optimization exemption for VPN background operation
     */
    private fun requestBatteryOptimizationExemption() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                if (!powerManager.isIgnoringBatteryOptimizations(packageName)) {
                    Log.i(TAG, "🔋 Requesting battery optimization exemption for VPN background operation")
                    val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                        data = Uri.parse("package:$packageName")
                    }
                    startActivity(intent)
                } else {
                    Log.i(TAG, "✅ App already exempted from battery optimization")
                }
            } catch (e: Exception) {
                Log.w(TAG, "Failed to request battery optimization exemption: ${e.message}")
            }
        }
    }
}