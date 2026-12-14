import 'dart:io';

/// Where the tunnel's files are: xray.exe, wintun.dll and the geo databases next to
/// duality.exe (CMake installs them there from windows/tunnel/), and the running
/// configuration and logs in the app's local data folder.
final class WindowsTunnelPaths {
  /// The folder of xray.exe, wintun.dll, geoip.dat and geosite.dat.
  final String binDirectory;

  /// The folder of xray_config.json and of the logs folder.
  final String dataDirectory;

  const WindowsTunnelPaths({required this.binDirectory, required this.dataDirectory});

  /// The paths of the app: the folder of the running executable, and
  /// `%LOCALAPPDATA%\Duality VPN`.
  factory WindowsTunnelPaths.forApp() {
    final localAppData = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return WindowsTunnelPaths(
      binDirectory: File(Platform.resolvedExecutable).parent.path,
      dataDirectory: '$localAppData\\Duality VPN',
    );
  }

  String get xrayExecutable => '$binDirectory\\xray.exe';

  String get xrayConfig => '$dataDirectory\\xray_config.json';

  String get logDirectory => '$dataDirectory\\logs';

  /// What the tunnel did: connects, commands and their output, failures.
  String get tunnelLog => '$logDirectory\\tunnel.log';

  /// What xray.exe printed.
  String get xrayLog => '$logDirectory\\xray.log';
}
