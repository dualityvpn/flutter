// Package libXray provides xray-core and tun2socks functionality for mobile platforms
package libXray

import (
	"bytes"
	"context"
	"crypto/md5"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"runtime/debug"
	"sync"
	"syscall"

	// Import ALL xray-core features using the official distro/all package
	// This includes all protocols, transports, balancer strategies, etc.
	_ "github.com/xtls/xray-core/main/distro/all"

	// Additional imports matching official XTLS/libXray
	"github.com/xtls/xray-core/common/platform"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/infra/conf/serial"
	_ "github.com/xtls/xray-core/main/commands/base"
	xinternet "github.com/xtls/xray-core/transport/internet"

	// tun2socks
	"github.com/xjasonlyu/tun2socks/v2/engine"
)

var (
	xrayInstance *core.Instance
	xrayMutex    sync.Mutex
	xrayCtx      context.Context
	xrayCancel   context.CancelFunc
)

// Logger interface for logging from mobile
type Logger interface {
	Warning(msg string)
	Error(msg string)
	Write(data []byte) int64
}

// DialerController interface for socket protection on Android
type DialerController interface {
	ProtectFd(fd int64) bool
}

var (
	logger             Logger
	dialerController   DialerController
	listenerController DialerController
)

// InitLogger sets up the logger
func InitLogger(l Logger) string {
	logger = l
	return ""
}

// RegisterDialerController registers the dialer controller for socket protection
// This wires the callback into xray-core's transport layer (same as official XTLS/libXray)
func RegisterDialerController(controller DialerController) string {
	dialerController = controller

	// Wire into xray-core's transport layer for socket protection
	xinternet.RegisterDialerController(func(network, address string, conn syscall.RawConn) error {
		return conn.Control(func(fd uintptr) {
			if dialerController != nil {
				dialerController.ProtectFd(int64(fd))
			}
		})
	})

	return ""
}

// RegisterListenerController registers the listener controller for socket protection
func RegisterListenerController(controller DialerController) string {
	listenerController = controller

	xinternet.RegisterListenerController(func(network, address string, conn syscall.RawConn) error {
		return conn.Control(func(fd uintptr) {
			if listenerController != nil {
				listenerController.ProtectFd(int64(fd))
			}
		})
	})

	return ""
}

// InitXray initializes xray with geo files directory
func InitXray(datDir string) {
	os.Setenv(platform.AssetLocation, datDir)
	os.Setenv(platform.CertLocation, datDir)
}

// RunXray starts xray-core with the given configuration
func RunXray(datDir string, configPath string, maxMemory int64) (result string) {
	// Recover from any panics to prevent crashes
	defer func() {
		if r := recover(); r != nil {
			errMsg := fmt.Sprintf("PANIC in RunXray: %v", r)
			if logger != nil {
				logger.Error(errMsg)
			}
			result = errMsg
		}
	}()

	xrayMutex.Lock()
	defer xrayMutex.Unlock()

	if xrayInstance != nil {
		return "xray is already running"
	}

	// Set environment for geo files (using platform constants like official libXray)
	os.Setenv(platform.AssetLocation, datDir)
	os.Setenv(platform.CertLocation, datDir)

	if logger != nil {
		logger.Warning(fmt.Sprintf("Starting xray-core with config: %s", configPath))
	}

	// Read config file
	configData, err := os.ReadFile(configPath)
	if err != nil {
		return fmt.Sprintf("failed to read config file: %v", err)
	}

	// Use serial.DecodeJSONConfig to parse JSON (like go-tun2socks-build)
	// This approach handles the config structure better
	jsonConfig, err := serial.DecodeJSONConfig(bytes.NewReader(configData))
	if err != nil {
		return fmt.Sprintf("failed to decode JSON config: %v", err)
	}

	// Build protobuf config from JSON config
	pbConfig, err := jsonConfig.Build()
	if err != nil {
		return fmt.Sprintf("failed to build config: %v", err)
	}

	// Create xray instance from protobuf config
	instance, err := core.New(pbConfig)
	if err != nil {
		return fmt.Sprintf("failed to create xray instance: %v", err)
	}

	// Start xray
	xrayCtx, xrayCancel = context.WithCancel(context.Background())
	if err := instance.Start(); err != nil {
		return fmt.Sprintf("failed to start xray: %v", err)
	}

	xrayInstance = instance

	// Free OS memory after startup (like official libXray)
	debug.FreeOSMemory()

	if logger != nil {
		logger.Warning("xray-core started successfully")
	}

	return ""
}

// StopXray stops the running xray instance
func StopXray() (result string) {
	// Recover from any panics to prevent crashes
	defer func() {
		if r := recover(); r != nil {
			errMsg := fmt.Sprintf("PANIC in StopXray: %v", r)
			if logger != nil {
				logger.Error(errMsg)
			}
			result = errMsg
		}
	}()

	xrayMutex.Lock()
	defer xrayMutex.Unlock()

	if xrayInstance == nil {
		return ""
	}

	if logger != nil {
		logger.Warning("Stopping xray-core...")
	}

	if xrayCancel != nil {
		xrayCancel()
	}

	if err := xrayInstance.Close(); err != nil {
		return fmt.Sprintf("failed to stop xray: %v", err)
	}

	xrayInstance = nil
	xrayCtx = nil
	xrayCancel = nil

	if logger != nil {
		logger.Warning("xray-core stopped successfully")
	}

	return ""
}

// IsRunning returns true if both xray and tun2socks are running
func IsRunning() bool {
	xrayMutex.Lock()
	xrayOk := xrayInstance != nil
	xrayMutex.Unlock()

	tun2socksMutex.Lock()
	tun2socksOk := tun2socksRunning
	tun2socksMutex.Unlock()

	return xrayOk && tun2socksOk
}

// GetStatus returns the current status of xray and tun2socks
func GetStatus() string {
	xrayMutex.Lock()
	xrayOk := xrayInstance != nil
	xrayMutex.Unlock()

	tun2socksMutex.Lock()
	tun2socksOk := tun2socksRunning
	tun2socksMutex.Unlock()

	return fmt.Sprintf("xray=%v,tun2socks=%v", xrayOk, tun2socksOk)
}

// Tun2SocksConfig holds configuration for tun2socks
type Tun2SocksConfig struct {
	MTU      int64
	Proxy    string // e.g., "socks5://127.0.0.1:10808"
	Device   string // e.g., "fd://123"
	LogLevel string
}

var (
	tun2socksRunning bool
	tun2socksMutex   sync.Mutex
	tun2socksKey     *engine.Key
)

// StartTun2Socks starts the tun2socks tunnel using xjasonlyu/tun2socks engine
func StartTun2Socks(config *Tun2SocksConfig, tunFd int64) (result string) {
	// Recover from any panics to prevent crashes
	defer func() {
		if r := recover(); r != nil {
			errMsg := fmt.Sprintf("PANIC in StartTun2Socks: %v", r)
			if logger != nil {
				logger.Error(errMsg)
			}
			result = errMsg
		}
	}()

	tun2socksMutex.Lock()
	defer tun2socksMutex.Unlock()

	if tun2socksRunning {
		return "tun2socks is already running"
	}

	// Build device string for file descriptor
	device := fmt.Sprintf("fd://%d", tunFd)
	if config.Device != "" {
		device = config.Device
	}

	// Configure tun2socks engine
	tun2socksKey = &engine.Key{
		MTU:      int(config.MTU),
		Proxy:    config.Proxy,
		Device:   device,
		LogLevel: config.LogLevel,
	}

	if logger != nil {
		logger.Warning(fmt.Sprintf("Starting tun2socks with MTU=%d, proxy=%s, device=%s", config.MTU, config.Proxy, device))
	}

	// Start tun2socks engine
	engine.Insert(tun2socksKey)
	engine.Start()

	tun2socksRunning = true

	if logger != nil {
		logger.Warning(fmt.Sprintf("tun2socks started successfully with proxy: %s, device: %s", config.Proxy, device))
	}

	return ""
}

// StopTun2Socks stops the tun2socks tunnel
func StopTun2Socks() (result string) {
	// Recover from any panics to prevent crashes
	defer func() {
		if r := recover(); r != nil {
			errMsg := fmt.Sprintf("PANIC in StopTun2Socks: %v", r)
			if logger != nil {
				logger.Error(errMsg)
			}
			result = errMsg
		}
	}()

	tun2socksMutex.Lock()
	defer tun2socksMutex.Unlock()

	if !tun2socksRunning {
		return ""
	}

	if logger != nil {
		logger.Warning("Stopping tun2socks...")
	}

	tun2socksRunning = false
	tun2socksKey = nil

	// Stop the engine
	engine.Stop()

	if logger != nil {
		logger.Warning("tun2socks stopped successfully")
	}

	return ""
}

// QueryStats queries xray statistics
func QueryStats(server string, dir string) string {
	return ""
}

// XrayVersion returns the xray-core version
func XrayVersion() string {
	return core.Version()
}

// TestXray tests if the configuration is valid
func TestXray(datDir string, configPath string) string {
	os.Setenv(platform.AssetLocation, datDir)
	os.Setenv(platform.CertLocation, datDir)

	// Read config file
	configData, err := os.ReadFile(configPath)
	if err != nil {
		return fmt.Sprintf("failed to read config file: %v", err)
	}

	// Use serial.DecodeJSONConfig to parse JSON
	jsonConfig, err := serial.DecodeJSONConfig(bytes.NewReader(configData))
	if err != nil {
		return fmt.Sprintf("failed to decode JSON config: %v", err)
	}

	// Build protobuf config to validate
	_, err = jsonConfig.Build()
	if err != nil {
		return fmt.Sprintf("failed to build config: %v", err)
	}

	return ""
}

// CustomUUID generates a UUID v5 based on the input text
func CustomUUID(text string) string {
	hash := md5.Sum([]byte(text))
	return fmt.Sprintf("%x-%x-%x-%x-%x", hash[0:4], hash[4:6], hash[6:8], hash[8:10], hash[10:16])
}

// Helper to copy file
func copyFile(src, dst string) error {
	sourceFile, err := os.Open(src)
	if err != nil {
		return err
	}
	defer sourceFile.Close()

	destFile, err := os.Create(dst)
	if err != nil {
		return err
	}
	defer destFile.Close()

	_, err = io.Copy(destFile, sourceFile)
	return err
}

// Helper to check if file exists
func fileExists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}

// GetGeoFilePath returns the full path to a geo file
func GetGeoFilePath(datDir, filename string) string {
	return filepath.Join(datDir, filename)
}
