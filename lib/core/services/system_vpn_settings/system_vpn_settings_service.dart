/// The system VPN settings of Android. The kill switch on Android is a system
/// setting (Always-on VPN with "Block connections without VPN"): an app cannot
/// turn it on, only open the screen where the user does.
abstract interface class SystemVpnSettingsService {
  /// Opens the system VPN settings. Does nothing on other platforms.
  Future<void> openVpnSettings();
}
