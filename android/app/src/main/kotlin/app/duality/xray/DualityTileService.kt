package app.duality.xray

import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.graphics.drawable.Icon
import android.net.VpnService
import android.os.Build
import android.os.IBinder
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import android.util.Log
import app.duality.DualityConfigStore
import app.duality.MainActivity

/**
 * Quick Settings Tile for Duality VPN
 * Allows users to toggle VPN from Android Quick Settings panel
 */
// Open: the manifest declares the tile as a subclass of this one named after the application id,
// generated at build time (android/app/build.gradle.kts, "Components named after the application id").
open class DualityTileService : TileService() {

    private val TAG = "DualityTileService"

    private var vpnService: DualityVpnService? = null
    private var isBound = false

    private val vpnStateReceiver = object : android.content.BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            Log.d(TAG, "VPN state changed, updating tile")
            updateTile()
        }
    }
    
    private val serviceConnection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
            try {
                val binder = service as? DualityVpnService.LocalBinder
                if (binder != null) {
                    vpnService = binder.getService()
                    isBound = true
                    Log.d(TAG, "VPN service connected to tile")
                } else {
                    Log.e(TAG, "Failed to cast IBinder to LocalBinder")
                    isBound = false
                    vpnService = null
                }
                updateTile()
            } catch (e: ClassCastException) {
                Log.e(TAG, "ClassCastException binding to VPN service", e)
                isBound = false
                vpnService = null
                updateTile()
            }
        }
        
        override fun onServiceDisconnected(name: ComponentName?) {
            vpnService = null
            isBound = false
            Log.d(TAG, "VPN service disconnected from tile")
            updateTile()
        }
    }
    
    override fun onTileAdded() {
        super.onTileAdded()
        Log.d(TAG, "Duality VPN tile added to Quick Settings")
        updateTile()
    }
    
    override fun onStartListening() {
        super.onStartListening()
        Log.d(TAG, "Tile listening started")

        // Initialize config store
        DualityConfigStore.init(this)

        // Register broadcast receiver for VPN state changes.
        // The 3-arg overload (and RECEIVER_NOT_EXPORTED) only exists on API 33+;
        // calling it on lower API levels throws NoSuchMethodError (minSdk = 24).
        val filter = android.content.IntentFilter().apply {
            addAction(DualityVpnService.ACTION_VPN_STATE_CHANGED)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(vpnStateReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(vpnStateReceiver, filter)
        }

        // Only bind if service is actually running
        if (DualityVpnService.isServiceRunning(this)) {
            val intent = Intent(this, DualityVpnService::class.java)
            bindService(intent, serviceConnection, Context.BIND_ABOVE_CLIENT)
        }

        updateTile()
    }
    
    override fun onStopListening() {
        super.onStopListening()
        Log.d(TAG, "Tile listening stopped")

        // Unregister broadcast receiver
        try {
            unregisterReceiver(vpnStateReceiver)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to unregister receiver: ${e.message}")
        }

        // Unbind from VPN service
        if (isBound) {
            unbindService(serviceConnection)
            isBound = false
        }
    }
    
    override fun onClick() {
        super.onClick()
        Log.d(TAG, "Duality VPN tile clicked")

        // Check actual VPN status from service, not just if service is running
        val currentStatus = DualityVpnService.getCurrentStatus(this)
        val isConnected = currentStatus == "connected" || currentStatus == "connecting"

        if (isConnected) {
            // Disconnect VPN
            Log.d(TAG, "User requested VPN disconnect from Quick Settings (status: $currentStatus)")
            DualityVpnService.stopVpn(this)
            // Immediately update tile to show disconnecting state
            updateTile()
            showToast("VPN Disconnecting...")
        } else {
            // Connect VPN - check permission first
            val vpnIntent = VpnService.prepare(applicationContext)
            if (vpnIntent != null) {
                Log.w(TAG, "VPN permission required for Quick Settings tile")
                // Request permission by opening main app
                val mainIntent = MainActivity.launchIntent(applicationContext)
                mainIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                openApp(mainIntent)
                showToast("Please grant VPN permission in app")
            } else {
                // Permission already granted, connect with saved config
                try {
                    val lastConfig = DualityConfigStore.getLastConfig()
                    if (!lastConfig.isNullOrEmpty()) {
                        Log.d(TAG, "Starting VPN from Quick Settings with saved config")
                        DualityVpnService.startVpn(this, lastConfig)
                        showToast("VPN Connecting...")
                        // Immediately update tile to show connecting state
                        updateTile()
                    } else {
                        Log.w(TAG, "No saved config for Quick Settings VPN start")
                        showToast("Please connect via app first")
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Failed to start VPN from Quick Settings: ${e.message}")
                    showToast("Failed to connect VPN")
                }
            }
        }
    }
    
    // The Intent overload throws on Android 14+; the PendingIntent one only exists there.
    private fun openApp(intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pendingIntent = PendingIntent.getActivity(applicationContext, 0, intent, PendingIntent.FLAG_IMMUTABLE)
            startActivityAndCollapse(pendingIntent)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }

    // Tile.subtitle exists from API 29; on older Android it throws NoSuchMethodError (minSdk = 24).
    private fun setSubtitle(tile: Tile, text: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = text
        }
    }

    private fun updateTile() {
        val tile = qsTile ?: return

        // Get actual VPN status from service
        val currentStatus = DualityVpnService.getCurrentStatus(this)

        when (currentStatus) {
            "connected" -> {
                tile.state = Tile.STATE_ACTIVE
                tile.label = "Duality VPN"
                setSubtitle(tile, "Connected")
                tile.icon = Icon.createWithResource(this, android.R.drawable.ic_lock_lock)
            }
            "connecting" -> {
                tile.state = Tile.STATE_ACTIVE
                tile.label = "Duality VPN"
                setSubtitle(tile, "Connecting...")
                tile.icon = Icon.createWithResource(this, android.R.drawable.ic_lock_lock)
            }
            "disconnecting" -> {
                tile.state = Tile.STATE_UNAVAILABLE
                tile.label = "Duality VPN"
                setSubtitle(tile, "Disconnecting...")
                tile.icon = Icon.createWithResource(this, android.R.drawable.ic_lock_lock)
            }
            else -> {
                // disconnected, error, or null (service not running)
                tile.state = Tile.STATE_INACTIVE
                tile.label = "Duality VPN"
                setSubtitle(tile, "Tap to connect")
                tile.icon = Icon.createWithResource(this, android.R.drawable.ic_lock_lock)
            }
        }

        tile.updateTile()
        Log.d(TAG, "Tile updated - Status: $currentStatus")
    }
    
    private fun showToast(message: String) {
        // Note: Toast from TileService requires special handling
        Log.i(TAG, "Tile message: $message")
    }
    
    override fun onTileRemoved() {
        super.onTileRemoved()
        Log.d(TAG, "Duality VPN tile removed from Quick Settings")
    }
}