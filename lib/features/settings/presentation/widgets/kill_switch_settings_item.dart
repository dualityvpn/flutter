import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/settings/presentation/widgets/settings_item.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

/// The kill switch row of Settings (Android). The app cannot block traffic
/// outside the VPN by itself; the row says which system setting does and opens
/// the system VPN settings.
class KillSwitchSettingsItem extends StatelessWidget {
  final VoidCallback onPressed;

  const KillSwitchSettingsItem({
    super.key,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsItem(
      title: S.current.settingsKillSwitchTitle,
      subtitle: S.current.settingsKillSwitchSystemDescription,
      asset: AssetsCatalog.lock,
      onPressed: onPressed,
    );
  }
}
