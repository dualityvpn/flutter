import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class PremiumBottomNavigationBar extends StatelessWidget {
  const PremiumBottomNavigationBar({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(
          left: 16.0,
          right: 16.0,
          bottom: 16.0,
        ),
        child: ElevatedButton.icon(
          onPressed: () => getIt<SubscriptionNavigationService>().navigateToSubscription(context),
          label: Text(S.current.selectedServerUpgradeButtonTitle),
          icon: SvgPicture.asset(
            AssetsCatalog.lightning,
            colorFilter: const ColorFilter.mode(AppColors.white, BlendMode.srcIn),
          ),
          iconAlignment: IconAlignment.end,
        ),
      ),
    );
  }
}
