import 'dart:io';

import 'package:duality/core/services/vpn/tunnel/method_channel_tunnel_platform.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_platform.dart';
import 'package:injectable/injectable.dart';

/// The one place that picks the tunnel of the platform the app runs on. The rest of the app
/// talks to [TunnelPlatform] only.
@module
abstract class TunnelPlatformModule {
  @singleton
  TunnelPlatform get tunnelPlatform =>
      Platform.isWindows ? WindowsTunnelPlatform.forApp() : MethodChannelTunnelPlatform();
}
