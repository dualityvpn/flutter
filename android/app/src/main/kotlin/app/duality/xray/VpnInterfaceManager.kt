package app.duality.xray

import android.net.IpPrefix
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log
import org.json.JSONObject
import java.net.InetAddress

/**
 * Manages VPN interface creation and configuration.
 * Follows Single Responsibility Principle - only handles VPN interface.
 */
class VpnInterfaceManager(private val vpnService: VpnService) {
    
    companion object {
        private const val TAG = "VpnInterfaceManager"
        private const val DEFAULT_VPN_ADDRESS = "10.0.0.2"
        private const val DEFAULT_VPN_ROUTE = "0.0.0.0"
        private const val DEFAULT_DNS_SERVER = "8.8.8.8"
        private const val DEFAULT_SEARCH_DOMAIN = "local"
        private const val DEFAULT_MTU = 1500
    }
    
    private var tunInterface: ParcelFileDescriptor? = null
    
    /**
     * Creates VPN interface with given configuration
     */
    fun createInterface(config: JSONObject): ParcelFileDescriptor? {
        return try {
            Log.i(TAG, "Creating VPN interface")

            // Close previous interface safely before creating new one
            closeInterface()

            val builder = vpnService.Builder()
            buildVpnInterface(config, builder)

            val newInterface = builder.establish()
            if (newInterface != null) {
                tunInterface = newInterface
                Log.i(TAG, "VPN interface created successfully")
            } else {
                Log.e(TAG, "Failed to create VPN interface: permission not granted or revoked")
            }

            newInterface
        } catch (e: Exception) {
            Log.e(TAG, "Error creating VPN interface", e)
            null
        }
    }
    
    /**
     * Closes the current VPN interface. Safe to call after detachInterfaceFd():
     * tunInterface is null in that case and this is a no-op.
     */
    fun closeInterface() {
        val currentInterface = tunInterface
        if (currentInterface != null) {
            tunInterface = null // Set to null first to prevent double-close
            try {
                currentInterface.close()
                Log.i(TAG, "VPN interface closed")
            } catch (e: Exception) {
                Log.e(TAG, "Error closing VPN interface", e)
            }
        }
    }

    /**
     * Detaches and returns the raw tun fd, transferring ownership to the caller
     * (typically native Tun2Socks, which will close it on shutdown).
     *
     * After this call, tunInterface is null and closeInterface() becomes a no-op —
     * this is what prevents the fdsan double-close SIGABRT that happens when the
     * Java PFD wrapper tries to close a fd that native code has already closed.
     *
     * Returns -1 if there is no active interface.
     */
    fun detachInterfaceFd(): Int {
        val currentInterface = tunInterface ?: return -1
        return try {
            val fd = currentInterface.detachFd()
            tunInterface = null
            Log.i(TAG, "VPN interface fd detached (ownership transferred to native): $fd")
            fd
        } catch (e: Exception) {
            Log.e(TAG, "Error detaching VPN interface fd", e)
            tunInterface = null
            -1
        }
    }

    /**
     * Gets the current VPN interface
     */
    fun getInterface(): ParcelFileDescriptor? = tunInterface

    /**
     * Checks if interface is active
     */
    fun isInterfaceActive(): Boolean = tunInterface != null
    
    /**
     * Builds VPN interface configuration from JSON config
     */
    private fun buildVpnInterface(config: JSONObject, builder: VpnService.Builder) {
        try {
            // Extract VPN settings or use defaults
            val vpnAddress = config.optString("vpnAddress", DEFAULT_VPN_ADDRESS)
            val vpnRoute = config.optString("vpnRoute", DEFAULT_VPN_ROUTE)
            val dnsServer = config.optString("dnsServer", DEFAULT_DNS_SERVER)
            val searchDomain = config.optString("searchDomain", DEFAULT_SEARCH_DOMAIN)
            val mtu = config.optInt("mtu", DEFAULT_MTU)
            
            // Configure session name
            builder.setSession("Duality VPN")
            
            // Add VPN address
            builder.addAddress(vpnAddress, 24)
            Log.d(TAG, "Added VPN address: $vpnAddress/24")
            
            // Add routes
            if (vpnRoute == "0.0.0.0") {
                // Route all traffic through VPN
                builder.addRoute("0.0.0.0", 0)
                Log.d(TAG, "Added default route: 0.0.0.0/0")
            } else {
                // Add custom routes
                val routes = vpnRoute.split(",")
                routes.forEach { route ->
                    val parts = route.trim().split("/")
                    if (parts.size == 2) {
                        val address = parts[0]
                        val prefix = parts[1].toIntOrNull() ?: 32
                        builder.addRoute(address, prefix)
                        Log.d(TAG, "Added route: $address/$prefix")
                    }
                }
            }
            
            // Add DNS servers
            val dnsServers = dnsServer.split(",")
            dnsServers.forEach { dns ->
                val trimmedDns = dns.trim()
                if (isValidIpAddress(trimmedDns)) {
                    builder.addDnsServer(trimmedDns)
                    Log.d(TAG, "Added DNS server: $trimmedDns")
                }
            }
            
            // Add search domain
            if (searchDomain.isNotEmpty()) {
                builder.addSearchDomain(searchDomain)
                Log.d(TAG, "Added search domain: $searchDomain")
            }
            
            // Set MTU
            if (mtu > 0) {
                builder.setMtu(mtu)
                Log.d(TAG, "Set MTU: $mtu")
            }
            
            // Configure excluded applications
            configureExcludedApps(config, builder)

            // No allowBypass(): apps under the VPN cannot move their traffic to the
            // underlying network (bindProcessToNetwork and the like).
            //
            // IPv6: the builder gets no IPv6 address, route or DNS server, so Android
            // blocks all IPv6 traffic of the apps under the VPN (VpnService.Builder.allowFamily).
            // It does not leave outside the tunnel; apps fall back to IPv4.

            Log.i(TAG, "VPN interface configuration completed")
            
        } catch (e: Exception) {
            Log.e(TAG, "Error building VPN interface", e)
            throw e
        }
    }
    
    /**
     * Configures applications to exclude from VPN
     */
    private fun configureExcludedApps(config: JSONObject, builder: VpnService.Builder) {
        try {
            val excludedApps = config.optJSONArray("excludedApps")
            excludedApps?.let { apps ->
                for (i in 0 until apps.length()) {
                    val packageName = apps.getString(i)
                    try {
                        builder.addDisallowedApplication(packageName)
                        Log.d(TAG, "Excluded app: $packageName")
                    } catch (e: Exception) {
                        Log.w(TAG, "Failed to exclude app: $packageName", e)
                    }
                }
            }
            
            // Always exclude our own app to prevent loops
            try {
                builder.addDisallowedApplication(vpnService.packageName)
                Log.d(TAG, "Excluded own app: ${vpnService.packageName}")
            } catch (e: Exception) {
                Log.w(TAG, "Failed to exclude own app", e)
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Error configuring excluded apps", e)
        }
    }
    
    /**
     * Validates IP address format
     */
    private fun isValidIpAddress(ip: String): Boolean {
        return try {
            InetAddress.getByName(ip)
            true
        } catch (e: Exception) {
            Log.w(TAG, "Invalid IP address: $ip")
            false
        }
    }
}