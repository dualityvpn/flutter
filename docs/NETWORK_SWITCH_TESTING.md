# On-Device Testing: Android WiFi ↔ Cellular Fast Reconnect (Phase 1)

This guide explains how to verify the Android network-switch reconnect fix on a **real
device**. It cannot be exercised on an emulator in any meaningful way — an emulator does
not perform a real WiFi↔cellular handover, so the `ConnectivityManager.NetworkCallback`
never reports the transport change we react to.

## What this does

The Android VPN runs Xray-core + tun2socks (via the custom `libXray` AAR) inside
`DualityVpnService`. Xray does not survive an underlying-network change on its own: after a
WiFi→cellular handover its sockets stay bound to the dead interface and traffic hangs until
TCP timeout.

`NetworkChangeMonitor` (new) registers a `ConnectivityManager.NetworkCallback` while the
tunnel is up. On a meaningful transport change it:

1. Detects the change and computes a "path signature" (transport + capabilities +
   interface name); only meaningful changes trigger work; the first callback is swallowed.
2. Debounces the burst of callbacks (1.0 s) into a single restart.
3. Rate-caps restarts (anti-loop safety valve).

On a confirmed change `DualityVpnService.restartStack()`:

1. `stopXrayRuntime()` — stops tun2socks + Xray, immediately killing stale sockets bound to
   the dead interface (this is the "fast" part; no TCP-timeout wait).
2. Recreates the VPN interface (`VpnInterfaceManager.createInterface`).
3. Pins the tunnel to the new transport with `setUnderlyingNetworks(activeNetwork)`.
4. `startXrayRuntime()` — restarts Xray + tun2socks over the new interface.

> Note: per-socket protection (`VpnService.protect(fd)` via the libXray `DialerController`)
> was already in place — that is the Android equivalent of iOS `IP_BOUND_IF`. This change
> adds the missing restart-on-handover half.

## Reproduce the handover

1. Install a build on a physical Android phone with both WiFi and a cellular data plan.
2. Connect the VPN while on **WiFi**.
3. Start continuous traffic: a long `ping`, a large download, or a video stream.
4. Force the handover:
   - Turn **WiFi off** (device falls back to mobile data), or
   - Toggle **Airplane mode on then off**, or
   - Walk out of WiFi range.
5. Observe traffic resume shortly after the switch. Repeat in reverse (cellular → WiFi).

## Read the logs (measure reconnect time)

All network-switch logs use the logcat tag **`netswitch`**.

### Filter with adb

```sh
adb logcat -s netswitch
```

Or, to also see the surrounding service lifecycle:

```sh
adb logcat -s netswitch:V DualityVpnService:I
```

### The lines to grep

A handover produces this sequence:

```
netpath: change detected (onCapabilitiesChanged) <old sig> -> <new sig>
netpath: debounced, restarting
netpath: stack stopped (Δt <ms> ms)
netpath: underlying network set to <Network>
netpath: stack restarted (total Δt <ms> ms)
```

- **`netpath: change detected`** — the handover was noticed.
- **`netpath: debounced, restarting`** — fires ~1.0 s later.
- **`netpath: stack stopped (Δt N ms)`** — teardown time.
- **`netpath: stack restarted (total Δt N ms)`** — **the headline number**: the full
  stop→recreate-interface→start time. Grep it:

```sh
adb logcat -s netswitch | grep "stack restarted"
```

Compare that `total Δt` to the *before* behaviour (old build, where a WiFi→cellular switch
hangs until stale TCP connections time out — often tens of seconds).

### Safety-valve log

Under rapid flapping (more than 3 restarts within 20 s):

```
netpath: rate-cap backoff — <n> restarts in 20s, cooling down 30s
```

Restarts are suppressed for a 30 s cooldown. Expected only under pathological flapping,
not a normal single handover.

## Tunable constants

In `NetworkChangeMonitor.Config`
(`android/app/src/main/kotlin/app/duality/xray/NetworkChangeMonitor.kt`):

| Constant | Default | Meaning |
|---|---|---|
| `DEBOUNCE_MS` | 1000 | Collapse a burst of callbacks into one restart. |
| `RATE_CAP_MAX_RESTARTS` | 3 | Max restarts inside the window before backoff. |
| `RATE_CAP_WINDOW_MS` | 20000 | Sliding window for counting restarts. |
| `RATE_CAP_COOLDOWN_MS` | 30000 | How long restarts are suppressed once the cap trips. |

These mirror the iOS constants in `DualityVPNProvider.NetSwitch` (the iOS app).
