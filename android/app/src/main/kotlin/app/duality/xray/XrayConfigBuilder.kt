package app.duality.xray

import android.util.Log
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * Handles Xray configuration parsing, validation and building.
 * Follows Single Responsibility Principle - only manages Xray configurations.
 */
class XrayConfigBuilder {

    companion object {
        private const val TAG = "XrayConfigBuilder"

        /**
         * Recursively removes null values from JSONObject to prevent xray-core parsing issues.
         * xray-core expects fields to be omitted rather than explicitly set to null.
         */
        fun removeNullValues(json: JSONObject): JSONObject {
            val keysToRemove = mutableListOf<String>()
            val keys = json.keys()

            while (keys.hasNext()) {
                val key = keys.next()
                when {
                    json.isNull(key) -> keysToRemove.add(key)
                    json.optJSONObject(key) != null -> removeNullValues(json.getJSONObject(key))
                    json.optJSONArray(key) != null -> removeNullValuesFromArray(json.getJSONArray(key))
                }
            }

            keysToRemove.forEach { json.remove(it) }
            return json
        }

        /**
         * Recursively removes null values from JSONArray
         */
        private fun removeNullValuesFromArray(array: JSONArray) {
            for (i in 0 until array.length()) {
                when {
                    !array.isNull(i) && array.optJSONObject(i) != null ->
                        removeNullValues(array.getJSONObject(i))
                    !array.isNull(i) && array.optJSONArray(i) != null ->
                        removeNullValuesFromArray(array.getJSONArray(i))
                }
            }
        }

    }
    
    /**
     * Validates VPN configuration JSON
     */
    fun validateConfig(config: String): Boolean {
        if (config.isBlank()) {
            Log.e(TAG, "Config is blank")
            return false
        }
        
        return try {
            val parsed = JSONObject(config)
            // Basic validation - ensure it's valid JSON and has required fields
            if (!parsed.has("outbounds") && !parsed.has("protocol")) {
                Log.e(TAG, "Config missing required fields (outbounds or protocol)")
                return false
            }
            
            // Additional validation for outbounds structure
            if (parsed.has("outbounds")) {
                val outbounds = parsed.getJSONArray("outbounds")
                if (outbounds.length() == 0) {
                    Log.e(TAG, "Config has empty outbounds array")
                    return false
                }
            }
            
            Log.d(TAG, "Config validation successful")
            true
        } catch (e: JSONException) {
            Log.e(TAG, "Config validation failed: invalid JSON", e)
            false
        }
    }
    
    /**
     * Extracts Xray configuration from VPN config.
     * Passes config through as-is (like iOS), only ensuring SOCKS inbound exists for tun2socks.
     */
    fun extractXrayConfig(config: JSONObject): JSONObject {
        return try {
            // Pass config through as-is, only add SOCKS inbound if missing
            Log.d(TAG, "Processing config as-is (no modifications)")

            // Ensure SOCKS inbound exists for tun2socks
            val existingInbounds = config.optJSONArray("inbounds") ?: JSONArray()
            config.put("inbounds", ensureSOCKSInbound(existingInbounds))

            config
        } catch (e: Exception) {
            Log.e(TAG, "Error extracting Xray config", e)
            throw IllegalArgumentException("Invalid VPN configuration format", e)
        }
    }
    
    /**
     * Builds complete Xray configuration ensuring all required sections exist
     */
    private fun buildCompleteXrayConfig(config: JSONObject): JSONObject {
        return try {
            val outbounds = config.getJSONArray("outbounds")

            JSONObject().apply {
                // Use existing sections if present, otherwise create defaults
                put("log", config.optJSONObject("log") ?: createLogConfig())

                // Pass through DNS config
                config.optJSONObject("dns")?.let { put("dns", it) }

                // Pass through routing config
                config.optJSONObject("routing")?.let {
                    put("routing", it)
                    Log.d(TAG, "Using routing config from v3 response")
                } ?: Log.w(TAG, "Missing routing config in v3 response - this may cause connection issues")

                // Pass through observatory config - REQUIRED for balancer fallbackTag
                config.optJSONObject("observatory")?.let {
                    put("observatory", it)
                    Log.d(TAG, "Including observatory config for health checks")
                }

                // Always ensure SOCKS inbound exists for Tun2Socks
                val existingInbounds = config.optJSONArray("inbounds") ?: JSONArray()
                put("inbounds", ensureSOCKSInbound(existingInbounds))

                // Use existing outbounds array
                put("outbounds", outbounds)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error building complete Xray config", e)
            throw IllegalArgumentException("Failed to build Xray configuration", e)
        }
    }

    /**
     * Builds Xray configuration from outbound settings
     */
    private fun buildXrayConfigFromOutbound(outboundSettings: JSONObject): JSONObject {
        return try {
            JSONObject().apply {
                put("log", createLogConfig())
                // DNS config should come from v3 response
                // Routing config should come from v3 response
                put("inbounds", createInboundsConfig())
                put("outbounds", JSONArray().apply {
                    put(outboundSettings)
                    put(createDirectOutbound())
                    // Block outbound should come from v3 response
                })
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error building Xray config from outbound", e)
            throw IllegalArgumentException("Failed to build Xray configuration from outbound", e)
        }
    }
    
    /**
     * Builds Xray configuration from protocol settings
     */
    private fun buildXrayConfigFromProtocol(config: JSONObject): JSONObject {
        return try {
            val protocol = config.getString("protocol")
            val settings = config.optJSONObject("settings") ?: JSONObject()
            
            val outbound = JSONObject().apply {
                put("protocol", protocol)
                put("settings", settings)
                
                // Add stream settings if available
                config.optJSONObject("streamSettings")?.let { 
                    put("streamSettings", it) 
                }
                
                put("tag", "proxy")
            }
            
            buildXrayConfigFromOutbound(outbound)
        } catch (e: Exception) {
            Log.e(TAG, "Error building Xray config from protocol", e)
            throw IllegalArgumentException("Failed to build Xray configuration from protocol", e)
        }
    }
    
    /**
     * Extracts server hostname from configuration
     */
    fun extractServerHostname(config: JSONObject): String {
        return try {
            when {
                config.has("outbounds") -> {
                    val outbounds = config.getJSONArray("outbounds")
                    if (outbounds.length() > 0) {
                        val firstOutbound = outbounds.getJSONObject(0)
                        extractHostnameFromOutbound(firstOutbound)
                    } else {
                        "Unknown Server"
                    }
                }
                config.has("address") -> config.getString("address")
                config.has("settings") -> {
                    val settings = config.getJSONObject("settings")
                    when {
                        settings.has("vnext") -> {
                            val vnext = settings.getJSONArray("vnext")
                            if (vnext.length() > 0) {
                                vnext.getJSONObject(0).optString("address", "Unknown Server")
                            } else "Unknown Server"
                        }
                        settings.has("servers") -> {
                            val servers = settings.getJSONArray("servers")
                            if (servers.length() > 0) {
                                servers.getJSONObject(0).optString("address", "Unknown Server")
                            } else "Unknown Server"
                        }
                        else -> "Unknown Server"
                    }
                }
                else -> "Unknown Server"
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error extracting server hostname", e)
            "Unknown Server"
        }
    }
    
    /**
     * Extracts hostname from outbound configuration
     */
    private fun extractHostnameFromOutbound(outbound: JSONObject): String {
        return try {
            val settings = outbound.optJSONObject("settings") ?: return "Unknown Server"
            
            when {
                settings.has("vnext") -> {
                    val vnext = settings.getJSONArray("vnext")
                    if (vnext.length() > 0) {
                        vnext.getJSONObject(0).optString("address", "Unknown Server")
                    } else "Unknown Server"
                }
                settings.has("servers") -> {
                    val servers = settings.getJSONArray("servers")
                    if (servers.length() > 0) {
                        servers.getJSONObject(0).optString("address", "Unknown Server")
                    } else "Unknown Server"
                }
                else -> "Unknown Server"
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error extracting hostname from outbound", e)
            "Unknown Server"
        }
    }
    
    /**
     * Creates default log configuration - minimal logging in production
     */
    private fun createLogConfig() = JSONObject().apply {
        // Use minimal logging level for production builds
        put("loglevel", "error")
    }
    
    
    
    /**
     * Ensures SOCKS inbound exists in the inbounds array
     */
    private fun ensureSOCKSInbound(existingInbounds: JSONArray): JSONArray {
        // Check if SOCKS inbound already exists on port 10808
        var hasSocksInbound = false
        for (i in 0 until existingInbounds.length()) {
            val inbound = existingInbounds.getJSONObject(i)
            if (inbound.optString("protocol") == "socks" && inbound.optInt("port") == 10808) {
                hasSocksInbound = true
                break
            }
        }
        
        // Add SOCKS inbound if not present
        return if (hasSocksInbound) {
            Log.d(TAG, "SOCKS inbound already exists")
            existingInbounds
        } else {
            Log.d(TAG, "Adding SOCKS inbound on port 10808")
            JSONArray().apply {
                // Add SOCKS inbound first
                put(createSOCKSInbound())
                // Add existing inbounds
                for (i in 0 until existingInbounds.length()) {
                    put(existingInbounds.getJSONObject(i))
                }
            }
        }
    }

    /**
     * Creates SOCKS inbound configuration
     */
    private fun createSOCKSInbound() = JSONObject().apply {
        put("tag", "socks")
        // Loopback only: without "listen" Xray binds every interface, and the proxy has no
        // authentication, so any device on the same network could use it.
        put("listen", "127.0.0.1")
        put("port", 10808)
        put("protocol", "socks")
        put("settings", JSONObject().apply {
            put("auth", "noauth")
            put("udp", true)
        })
        put("sniffing", JSONObject().apply {
            put("enabled", false) // Disabled due to QUIC sniffer panic bug in xray-core
        })
    }

    /**
     * Creates inbound configuration for SOCKS proxy
     */
    private fun createInboundsConfig() = JSONArray().apply {
        put(createSOCKSInbound())
    }
    
    /**
     * Creates direct outbound configuration
     */
    private fun createDirectOutbound() = JSONObject().apply {
        put("protocol", "freedom")
        put("tag", "direct")
    }
    
    
}