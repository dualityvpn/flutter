package app.duality.xray

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import app.duality.MainActivity
import app.duality.R
import java.text.SimpleDateFormat
import java.util.*

/**
 * Handles all notification-related functionality for the VPN service.
 * Follows Single Responsibility Principle - only manages notifications.
 */
class NotificationHandler(private val context: Context) {
    
    companion object {
        const val CHANNEL_ID = "duality_vpn_channel"
        const val NOTIFICATION_ID = 1
    }
    
    private val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private var connectionStartTime: Long = 0
    
    init {
        createNotificationChannel()
    }
    
    /**
     * Creates the notification channel (required for Android 8.0+)
     */
    fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Duality VPN Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows VPN connection status"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    /**
     * Creates notification for VPN service
     */
    fun createNotification(isConnected: Boolean, serverLocation: String? = null): Notification {
        val (title, text) = getNotificationContent(isConnected, serverLocation)

        // Main intent to open the app
        val mainIntent = MainActivity.launchIntent(context).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        val mainPendingIntent = PendingIntent.getActivity(
            context, 0, mainIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(mainPendingIntent)
            .setOngoing(isConnected) // Only persistent when connected
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false) // Hide timestamp
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)

        // Add disconnect action if connected
        if (isConnected) {
            val disconnectIntent = Intent(context, DualityVpnService::class.java).apply {
                action = DualityVpnService.ACTION_DISCONNECT
            }
            val disconnectPendingIntent = PendingIntent.getService(
                context, 1, disconnectIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            builder.addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "Disconnect",
                disconnectPendingIntent
            )
        }

        return builder.build()
    }
    
    /**
     * Updates the notification with current status
     */
    fun updateNotification(isConnected: Boolean, serverLocation: String? = null) {
        val notification = createNotification(isConnected, serverLocation)
        notificationManager.notify(NOTIFICATION_ID, notification)
    }
    
    /**
     * Marks connection start time for duration tracking
     */
    fun markConnectionStart() {
        connectionStartTime = System.currentTimeMillis()
    }
    
    /**
     * Clears connection start time
     */
    fun clearConnectionStart() {
        connectionStartTime = 0
    }
    
    /**
     * Gets notification title and text based on connection status
     */
    private fun getNotificationContent(isConnected: Boolean, serverLocation: String?): Pair<String, String> {
        return if (isConnected) {
            // Simple "Connected" message without technical details
            "Duality VPN" to "Connected"
        } else {
            "Duality VPN" to "Disconnected"
        }
    }
    
    /**
     * Calculates and formats connection duration
     */
    private fun getConnectionDuration(): String {
        if (connectionStartTime == 0L) return ""
        
        val duration = System.currentTimeMillis() - connectionStartTime
        val seconds = (duration / 1000) % 60
        val minutes = (duration / (1000 * 60)) % 60
        val hours = duration / (1000 * 60 * 60)
        
        return when {
            hours > 0 -> String.format("%02d:%02d:%02d", hours, minutes, seconds)
            minutes > 0 -> String.format("%02d:%02d", minutes, seconds)
            else -> String.format("00:%02d", seconds)
        }
    }
}