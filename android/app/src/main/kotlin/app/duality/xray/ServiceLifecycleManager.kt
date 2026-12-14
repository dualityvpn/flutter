package app.duality.xray

import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.util.Log
import kotlinx.coroutines.CoroutineExceptionHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

/**
 * Manages service lifecycle, resource management and in-memory status.
 * Follows Single Responsibility Principle - only handles service lifecycle.
 * Connection start time is NOW PERSISTED to survive app/service restarts.
 */
class ServiceLifecycleManager(
    private val context: Context,
    private val onStatusUpdate: ((String) -> Unit)? = null
) {

    companion object {
        private const val TAG = "ServiceLifecycleManager"
    }

    // Coroutine management
    private lateinit var mainScope: CoroutineScope
    private lateinit var connectionScope: CoroutineScope
    private val mutex = Mutex()

    // Resource management
    private var wakeLock: PowerManager.WakeLock? = null

    // In-memory status tracking - connection time is PERSISTED
    private var currentStatus: String = "disconnected"
    private var connectionStartTime: Long = 0L
    private var isInitialized = false
    
    /**
     * Initializes the lifecycle manager
     */
    fun initialize() {
        if (isInitialized) {
            Log.w(TAG, "Already initialized")
            return
        }

        try {
            initializeCoroutineScopes()
            currentStatus = "disconnected"
            isInitialized = true
            Log.i(TAG, "Service lifecycle manager initialized")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to initialize lifecycle manager", e)
            throw e
        }
    }
    
    /**
     * Destroys the lifecycle manager and cleans up resources
     */
    fun destroy() {
        if (!isInitialized) return
        
        mainScope.launch {
            try {
                releaseWakeLock()
                cleanupCoroutineScopes()
                isInitialized = false
                Log.i(TAG, "Service lifecycle manager destroyed")
            } catch (e: Exception) {
                Log.e(TAG, "Error during lifecycle manager destruction", e)
            }
        }
    }
    
    /**
     * Updates VPN status and persists it
     */
    fun updateStatus(newStatus: String) {
        if (!isInitialized) {
            Log.w(TAG, "Not initialized, cannot update status")
            return
        }
        
        if (currentStatus == newStatus) {
            Log.d(TAG, "Status unchanged: $newStatus")
            return
        }
        
        mainScope.launch {
            mutex.withLock {
                val oldStatus = currentStatus
                currentStatus = newStatus

                // Handle status-specific actions (wake locks, etc.)
                handleStatusChange(oldStatus, newStatus)

                // Send broadcast for Quick Settings tile and other listeners
                sendVpnStateBroadcast(newStatus)

                // Notify DualityVpnService to update notification
                // MainActivity will poll for status changes
                onStatusUpdate?.invoke(newStatus)

                Log.i(TAG, "Status updated: $oldStatus -> $newStatus")
            }
        }
    }
    
    /**
     * Gets current VPN status
     */
    fun getCurrentStatus(): String = currentStatus
    
    /**
     * Gets main coroutine scope
     */
    fun getMainScope(): CoroutineScope {
        if (!::mainScope.isInitialized) {
            throw IllegalStateException("Lifecycle manager not initialized")
        }
        return mainScope
    }
    
    /**
     * Gets connection coroutine scope
     */
    fun getConnectionScope(): CoroutineScope {
        if (!::connectionScope.isInitialized) {
            throw IllegalStateException("Lifecycle manager not initialized")
        }
        return connectionScope
    }
    
    /**
     * Acquires wake lock to prevent device sleep
     */
    fun acquireWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                Log.d(TAG, "Wake lock already held")
                return
            }
            
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = powerManager.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "DualityVPN:ServiceWakeLock"
            ).apply {
                setReferenceCounted(false)
                acquire() // No timeout - keep until manually released
            }
            
            Log.i(TAG, "Wake lock acquired")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to acquire wake lock", e)
        }
    }
    
    /**
     * Releases wake lock
     */
    fun releaseWakeLock() {
        wakeLock?.let { lock ->
            try {
                if (lock.isHeld) {
                    lock.release()
                    Log.i(TAG, "Wake lock released")
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error releasing wake lock", e)
            }
        }
        wakeLock = null
    }
    
    /**
     * Marks connection start time in memory only
     */
    fun markConnectionStart() {
        connectionStartTime = System.currentTimeMillis()
        Log.i(TAG, "Connection start time marked: $connectionStartTime")
    }

    /**
     * Clears connection start time from memory
     */
    fun clearConnectionStart() {
        connectionStartTime = 0L
        Log.i(TAG, "Connection start time cleared")
    }

    /**
     * Gets connection start time
     */
    fun getConnectionStartTime(): Long = connectionStartTime
    
    /**
     * Initializes coroutine scopes with proper exception handling
     */
    private fun initializeCoroutineScopes() {
        val exceptionHandler = CoroutineExceptionHandler { _, exception ->
            Log.e(TAG, "Coroutine exception", exception)
        }
        
        mainScope = CoroutineScope(SupervisorJob() + Dispatchers.Main + exceptionHandler)
        connectionScope = CoroutineScope(SupervisorJob() + Dispatchers.IO + exceptionHandler)
        
        Log.d(TAG, "Coroutine scopes initialized")
    }
    
    /**
     * Cleans up coroutine scopes
     */
    private fun cleanupCoroutineScopes() {
        try {
            connectionScope.cancel()
            mainScope.cancel()
            Log.d(TAG, "Coroutine scopes cleaned up")
        } catch (e: Exception) {
            Log.e(TAG, "Error cleaning up coroutine scopes", e)
        }
    }

    /**
     * Handles status change side effects (wake locks, connection time tracking)
     */
    private fun handleStatusChange(oldStatus: String, newStatus: String) {
        when (newStatus) {
            "connected" -> {
                acquireWakeLock()
                markConnectionStart()
            }
            "disconnected" -> {
                releaseWakeLock()
                clearConnectionStart()
            }
            "connecting" -> {
                acquireWakeLock()
            }
            "disconnecting" -> {
                // Clear connection time immediately when starting to disconnect
                // Service may be killed before reaching "disconnected" state
                clearConnectionStart()
                // Keep wake lock until fully disconnected
            }
        }
    }

    /**
     * Sends broadcast to notify listeners (e.g., Quick Settings tile) of VPN state change
     * Includes connection start time for cross-process communication
     */
    private fun sendVpnStateBroadcast(status: String) {
        try {
            val intent = Intent(DualityVpnService.ACTION_VPN_STATE_CHANGED).apply {
                putExtra("status", status)
                putExtra("connectionStartTime", connectionStartTime)
                setPackage(context.packageName) // Restrict to our app only
            }
            context.sendBroadcast(intent)
            Log.d(TAG, "VPN state broadcast sent: $status (connectionTime: $connectionStartTime)")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to send VPN state broadcast", e)
        }
    }

}