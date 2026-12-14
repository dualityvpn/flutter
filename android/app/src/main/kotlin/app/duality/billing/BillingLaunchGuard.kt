package app.duality.billing

import android.app.Activity
import android.app.Application
import android.app.PendingIntent
import android.content.Intent
import android.os.Bundle
import android.util.Log
import androidx.core.content.IntentCompat

/**
 * Keeps a broken Play Store from crashing the app when a purchase starts.
 *
 * Play Billing (8.0.0 to 9.1.0) only checks the Play Store's response code, then opens
 * ProxyBillingActivity, which calls getIntentSender() on the purchase window it was given.
 * Some Play Stores answer OK without a window. Before that activity is created, a missing
 * window is replaced with one that answers "cancelled", so the purchase fails with an error
 * instead of a crash.
 * onActivityPreCreated only exists from API 29; older Android is not covered.
 */
object BillingLaunchGuard : Application.ActivityLifecycleCallbacks {
    private const val TAG = "BillingLaunchGuard"
    private const val PROXY_ACTIVITY = "com.android.billingclient.api.ProxyBillingActivity"
    private const val BUY_INTENT = "BUY_INTENT"
    private const val IN_APP_MESSAGE_INTENT = "IN_APP_MESSAGE_INTENT"

    private var installed = false

    fun install(application: Application) {
        if (installed) return
        application.registerActivityLifecycleCallbacks(this)
        installed = true
    }

    override fun onActivityPreCreated(activity: Activity, savedInstanceState: Bundle?) {
        if (activity.javaClass.name != PROXY_ACTIVITY) return
        if (savedInstanceState != null) return
        if (!isWindowMissing(activity.intent)) return

        Log.w(TAG, "Play Store returned no purchase window; the purchase is cancelled")
        activity.intent.putExtra(BUY_INTENT, cancelledWindow(activity))
    }

    // The same choice ProxyBillingActivity makes: BUY_INTENT if present, else IN_APP_MESSAGE_INTENT.
    private fun isWindowMissing(intent: Intent): Boolean {
        val key = if (intent.hasExtra(BUY_INTENT)) BUY_INTENT else IN_APP_MESSAGE_INTENT
        return IntentCompat.getParcelableExtra(intent, key, PendingIntent::class.java) == null
    }

    private fun cancelledWindow(activity: Activity): PendingIntent {
        val intent = Intent(activity, CancelledPurchaseActivity::class.java)
        return PendingIntent.getActivity(activity, 0, intent, PendingIntent.FLAG_IMMUTABLE)
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
    override fun onActivityStarted(activity: Activity) {}
    override fun onActivityResumed(activity: Activity) {}
    override fun onActivityPaused(activity: Activity) {}
    override fun onActivityStopped(activity: Activity) {}
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
    override fun onActivityDestroyed(activity: Activity) {}
}
