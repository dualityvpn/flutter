package app.duality.xray

import libXray.LibXray
import libXray.DialerController
import libXray.Logger as LibLogger
import libXray.Tun2SocksConfig

/**
 * Wrapper for custom libXray library (xray-core + tun2socks).
 * This uses our custom Go wrapper that includes both xray-core and tun2socks.
 */
object XrayNative {

    /**
     * Runs xray-core with the given configuration file.
     * @param geoDir Directory containing geo data files
     * @param configPath Path to the xray config JSON file
     * @param maxMemory Maximum memory limit (passed to xray-core)
     * @return null on success, error message on failure
     */
    fun runXray(geoDir: String, configPath: String, maxMemory: Long): String? {
        return try {
            val result = LibXray.runXray(geoDir, configPath, maxMemory)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in runXray: ${e.message}"
        }
    }

    /**
     * Stops the running xray instance.
     * @return null on success, error message on failure
     */
    fun stopXray(): String? {
        return try {
            val result = LibXray.stopXray()
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in stopXray: ${e.message}"
        }
    }

    /**
     * Returns xray-core version string.
     */
    fun xrayVersion(): String {
        return try {
            LibXray.xrayVersion()
        } catch (e: Exception) {
            "unknown"
        }
    }

    /**
     * Checks if xray is currently running.
     */
    fun isRunning(): Boolean {
        return try {
            LibXray.isRunning()
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Gets the current status of xray and tun2socks.
     */
    fun getStatus(): String {
        return try {
            LibXray.getStatus()
        } catch (e: Exception) {
            "xray=false,tun2socks=false"
        }
    }

    /**
     * Initializes xray with assets path.
     */
    fun initXray(assetsPath: String) {
        try {
            LibXray.initXray(assetsPath)
        } catch (e: Exception) {
            // Ignore - initialization will happen in runXray
        }
    }

    /**
     * Registers a dialer controller for socket protection.
     * CRITICAL for Android VPN - protects sockets from going through VPN tunnel.
     */
    fun registerDialerController(controller: DialerController): String? {
        return try {
            val result = LibXray.registerDialerController(controller)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in registerDialerController: ${e.message}"
        }
    }

    /**
     * Registers a listener controller.
     */
    fun registerListenerController(controller: DialerController): String? {
        return try {
            val result = LibXray.registerListenerController(controller)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in registerListenerController: ${e.message}"
        }
    }

    /**
     * Initializes the logger for native code.
     */
    fun initLogger(logger: LibLogger): String? {
        return try {
            val result = LibXray.initLogger(logger)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in initLogger: ${e.message}"
        }
    }

    /**
     * Starts tun2socks with the given configuration.
     * @param mtu MTU for the TUN interface
     * @param proxy SOCKS5 proxy address (e.g., "socks5://127.0.0.1:10808")
     * @param device Device string (e.g., "fd://123")
     * @param fd TUN file descriptor
     * @return null on success, error message on failure
     */
    fun startTun2Socks(mtu: Int, proxy: String, device: String, fd: Long): String? {
        return try {
            val config = Tun2SocksConfig()
            config.mtu = mtu.toLong()
            config.proxy = proxy
            config.device = device
            config.logLevel = "warning"

            val result = LibXray.startTun2Socks(config, fd)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in startTun2Socks: ${e.message}"
        }
    }

    /**
     * Stops tun2socks.
     * @return null on success, error message on failure
     */
    fun stopTun2Socks(): String? {
        return try {
            val result = LibXray.stopTun2Socks()
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in stopTun2Socks: ${e.message}"
        }
    }

    /**
     * Tests if the xray configuration is valid.
     * @return null if config is valid, error message if invalid
     */
    fun testXray(geoDir: String, configPath: String): String? {
        return try {
            val result = LibXray.testXray(geoDir, configPath)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            "Exception in testXray: ${e.message}"
        }
    }

    /**
     * Queries xray statistics.
     */
    fun queryStats(server: String, dir: String): String? {
        return try {
            val result = LibXray.queryStats(server, dir)
            if (result.isEmpty()) null else result
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Generates a custom UUID based on input text.
     */
    fun customUUID(text: String): String {
        return try {
            LibXray.customUUID(text)
        } catch (e: Exception) {
            ""
        }
    }
}
