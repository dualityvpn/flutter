package app.duality.billing

import android.app.Activity
import android.os.Bundle

/** Stand-in purchase window used by [BillingLaunchGuard]: answers "cancelled" and closes. */
class CancelledPurchaseActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        finish()
    }
}
