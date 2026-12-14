package app.duality

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

private const val TAG = "DualityConfigStore"
// The preference files are named after the application id ("<application id>.config"), the name
// they have always had: an installed app keeps its saved configuration across updates.
private const val PREFS_FILE_SUFFIX = ".config"
private const val SECURE_PREFS_FILE_SUFFIX = "$PREFS_FILE_SUFFIX.secure"

// Config keys
private const val KEY_LAST_CONFIG = "last_vpn_config"
private const val KEY_HAS_SUCCESSFUL_CONNECTION = "has_successful_connection"
private const val KEY_LAST_CONNECTION_TIME = "last_connection_time"
private const val KEY_IS_AUTO_RECONNECT_ENABLED = "auto_reconnect_enabled"

/**
 * Configuration storage for Duality VPN - handles last config persistence
 * for system settings toggle and Always-On VPN support
 */
object DualityConfigStore {
    private lateinit var context: Context
    
    private val prefs: SharedPreferences
        get() = try {
            // Try to use encrypted shared preferences
            EncryptedSharedPreferences.create(
                context,
                context.packageName + SECURE_PREFS_FILE_SUFFIX,
                MasterKey.Builder(context)
                    .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
                    .build(),
                EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
                EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
            )
        } catch (e: Exception) {
            Log.e(TAG, "Failed to create encrypted preferences, using plaintext fallback: ${e.message}")
            context.getSharedPreferences(context.packageName + PREFS_FILE_SUFFIX, Context.MODE_PRIVATE)
        }
    
    fun init(context: Context) {
        Log.d(TAG, "Initialize DualityConfigStore")
        this.context = context.applicationContext
    }
    
    /**
     * Save the last successful VPN configuration
     */
    fun saveLastConfig(configJson: String) {
        Log.d(TAG, "Saving last successful config (${configJson.length} chars)")
        try {
            prefs.edit()
                .putString(KEY_LAST_CONFIG, configJson)
                .putBoolean(KEY_HAS_SUCCESSFUL_CONNECTION, true)
                .putLong(KEY_LAST_CONNECTION_TIME, System.currentTimeMillis())
                .apply()
            Log.i(TAG, "✅ Last config saved successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to save last config: ${e.message}")
        }
    }
    
    /**
     * Get the last successful VPN configuration
     * Used by system settings toggle and Always-On VPN
     */
    fun getLastConfig(): String? {
        return try {
            val config = prefs.getString(KEY_LAST_CONFIG, null)
            if (config != null) {
                Log.d(TAG, "Retrieved last config (${config.length} chars)")
            } else {
                Log.d(TAG, "No last config found")
            }
            config
        } catch (e: Exception) {
            Log.e(TAG, "Failed to get last config: ${e.message}")
            null
        }
    }
    
    /**
     * Check if we have ever had a successful connection
     */
    fun hasSuccessfulConnection(): Boolean {
        return try {
            val hasConnection = prefs.getBoolean(KEY_HAS_SUCCESSFUL_CONNECTION, false)
            Log.d(TAG, "Has successful connection: $hasConnection")
            hasConnection
        } catch (e: Exception) {
            Log.e(TAG, "Failed to check successful connection: ${e.message}")
            false
        }
    }
    
    /**
     * Get the timestamp of the last successful connection
     */
    fun getLastConnectionTime(): Long {
        return try {
            prefs.getLong(KEY_LAST_CONNECTION_TIME, 0L)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to get last connection time: ${e.message}")
            0L
        }
    }
    
    /**
     * Enable/disable auto-reconnect for network changes
     */
    fun setAutoReconnectEnabled(enabled: Boolean) {
        Log.d(TAG, "Setting auto-reconnect enabled: $enabled")
        try {
            prefs.edit()
                .putBoolean(KEY_IS_AUTO_RECONNECT_ENABLED, enabled)
                .apply()
        } catch (e: Exception) {
            Log.e(TAG, "Failed to set auto-reconnect: ${e.message}")
        }
    }
    
    /**
     * Check if auto-reconnect is enabled
     */
    fun isAutoReconnectEnabled(): Boolean {
        return try {
            prefs.getBoolean(KEY_IS_AUTO_RECONNECT_ENABLED, true) // Default to true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to check auto-reconnect: ${e.message}")
            true
        }
    }
    
    /**
     * Clear all stored configuration (for logout/reset)
     */
    fun clearConfig() {
        Log.d(TAG, "Clearing stored configuration")
        try {
            prefs.edit().clear().apply()
            Log.i(TAG, "✅ Configuration cleared successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to clear config: ${e.message}")
        }
    }
    
    /**
     * Debug method to log current stored state
     */
    fun logStoredState() {
        try {
            val hasConfig = getLastConfig() != null
            val hasConnection = hasSuccessfulConnection()
            val lastTime = getLastConnectionTime()
            val autoReconnect = isAutoReconnectEnabled()
            
            Log.d(TAG, "Stored state:")
            Log.d(TAG, "  - Has config: $hasConfig")
            Log.d(TAG, "  - Has successful connection: $hasConnection")
            Log.d(TAG, "  - Last connection: $lastTime")
            Log.d(TAG, "  - Auto-reconnect: $autoReconnect")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to log stored state: ${e.message}")
        }
    }
}