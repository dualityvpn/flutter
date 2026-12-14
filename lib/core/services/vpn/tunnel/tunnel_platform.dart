import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

/// The operating system side of the tunnel: what brings the tunnel up and down and reports
/// its state. One implementation per platform; `TunnelPlatformModule` picks it.
///
/// This file and the Windows implementation import no Flutter library, so the Windows
/// tunnel test (integration_test/windows_tunnel) runs them in a plain Dart process too.
abstract interface class TunnelPlatform {
  /// Starts the tunnel with the configuration from the backend. Completes when the
  /// platform accepted the request; [statusChanges] reports when the tunnel is up.
  Future<void> connect(ConfigWithOutbound config);

  /// Stops the tunnel. Completes when the platform has stopped it.
  Future<void> disconnect();

  /// Asks the platform for the state of the tunnel.
  Future<TunnelStatus> currentStatus();

  /// Each state the platform reports on its own: the tunnel came up, stopped or failed.
  Stream<TunnelStatus> get statusChanges;

  /// Forgets the configuration the platform keeps for starting without the app.
  Future<void> clearLastConfig();

  /// Whether a connection attempt is given up when the app leaves the foreground. True on
  /// a phone, where the system may stop a backgrounded app mid-attempt; false on a desktop,
  /// where losing focus (another window, an elevation prompt) is not leaving the app.
  bool get abandonsConnectingInBackground;
}
