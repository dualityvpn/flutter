package app.duality

/**
 * VPN connection status enum - Single source of truth for all status values
 * Prevents hardcoded strings and ensures consistency across components
 */
enum class VpnStatus(val value: String) {
    DISCONNECTED("disconnected"),
    CONNECTING("connecting"),
    CONNECTED("connected"),
    DISCONNECTING("disconnecting"),
    ERROR("error");
    
    companion object {
        /**
         * Parse string to VpnStatus, with fallback to DISCONNECTED
         */
        fun fromString(value: String?): VpnStatus {
            return values().find { it.value == value } ?: DISCONNECTED
        }
        
        /**
         * Check if status is a transient state that should be reset on app startup
         */
        fun isTransientStatus(status: VpnStatus): Boolean {
            return status == CONNECTING || status == DISCONNECTING
        }
    }
}