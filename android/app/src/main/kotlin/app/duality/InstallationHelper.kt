package app.duality

import android.content.Context
import android.os.Build

/**
 * Check if the app was installed from APK (sideloaded)
 * Returns true if installed from APK, false if from Play Store
 */
fun isInstalledFromApk(context: Context): Boolean {
    return try {
        val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            context.packageManager.getInstallSourceInfo(context.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getInstallerPackageName(context.packageName)
        }

        // If installer is null or not Play Store, it's an APK
        installer == null || !installer.contains("com.android.vending")
    } catch (e: Exception) {
        // Default to APK if unable to determine
        true
    }
}
