# LibXray - Custom Xray VPN Library

## Overview

This is a custom Go library that wraps xray-core and tun2socks for Android VPN functionality.

## Dependencies

- **xray-core**: v1.260206.0 (latest stable)
- **tun2socks**: v2.6.1-0.20260208023458-9c2ce3997995 (from main branch)
- **gvisor**: v0.0.0-20260122175437-89a5d21be8f0 (compatible with both xray-core and tun2socks)
- **Go**: 1.25.7

## Building

### Prerequisites

1. Go 1.25.7 or newer.
2. `gomobile` and `gobind` on `PATH`, installed at the `golang.org/x/mobile` version of `go.mod`:
   `go install golang.org/x/mobile/cmd/gomobile@<version>` and
   `go install golang.org/x/mobile/cmd/gobind@<version>`.
3. `ANDROID_HOME` pointing at an Android SDK with the NDK.

### Build Commands

From the repository root:

```bash
make libxray        # runs scripts/build_libxray.sh
```

The script checks the prerequisites and runs:

```bash
cd android/xray/libxray-src
gomobile bind -v -target=android -androidapi=21 -o ../libXray/libxray.aar .
```

The output path `android/xray/libXray/libxray.aar` is the one Gradle reads; a release build of
the library is pinned there in `deps/downloads.lock` (see the README of the repository). There is no
`-javapkg`: the Kotlin code imports the classes as `libXray.LibXray`, the Java package gomobile
derives from the Go package name.

## Known Issues

### QUIC Sniffer Panic (CRITICAL)

**Issue**: xray-core has a buffer overflow bug in the QUIC protocol sniffer that causes crashes:
```
panic: runtime error: slice bounds out of range [:2066] with capacity 2048
```

**Affected**: All Chrome/Chromium browsers using QUIC (HTTP/3)

**Workaround**: Sniffing is disabled in `XrayConfigBuilder.kt`:
```kotlin
put("sniffing", JSONObject().apply {
    put("enabled", false) // Disabled due to QUIC sniffer panic bug
})
```

**Impact**: Domain-based routing rules (e.g., `geosite:category-ru`) may not work properly without sniffing. IP-based rules (`geoip:ru`) still work.

**References**:
- https://github.com/XTLS/Xray-core/issues/4396
- https://github.com/XTLS/Xray-core/pull/4642

**Status**: Waiting for proper fix in xray-core. The fix PR was merged in April 2025 but the bug persists.

## Architecture

### Files

- `libxray.go` - Main Go wrapper exposing functions to Android via gomobile
- `go.mod` - Go module dependencies
- `go.sum` - Dependency checksums

### Exported Functions

- `InitXray(datDir string)` - Initialize xray with geo files directory
- `RunXray(datDir, configPath string, maxMemory int64)` - Start xray-core
- `StopXray()` - Stop xray-core
- `StartTun2Socks(config *Tun2SocksConfig, tunFd int64)` - Start tun2socks tunnel
- `StopTun2Socks()` - Stop tun2socks tunnel
- `IsRunning()` - Check if VPN is running
- `GetStatus()` - Get current status
- `XrayVersion()` - Get xray-core version
- `TestXray(datDir, configPath string)` - Validate configuration

## Changelog

### 2026-02-11
- Updated to xray-core v1.260206.0
- tun2socks is used directly (xjasonlyu/tun2socks)
- Updated tun2socks to latest main branch for gvisor compatibility
- Disabled sniffing as workaround for QUIC sniffer panic
- Removed deprecated `transport/internet/http` import
- Added `httpupgrade` and `splithttp` transport imports
