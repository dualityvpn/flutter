/// The VPN configuration the app asks the backend for: [v4] is the enhanced one, [v3] the
/// previous one, which the app connects with when [v4] does not connect.
enum VpnConfigVersion {
  v4,
  v3;

  /// The version to connect with when this one does not connect.
  VpnConfigVersion? get fallback => switch (this) {
    VpnConfigVersion.v4 => VpnConfigVersion.v3,
    VpnConfigVersion.v3 => null,
  };
}
