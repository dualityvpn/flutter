import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/services/subscription/subscription_navigation_service.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class PremiumButton extends StatelessWidget {
  const PremiumButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: () => getIt<SubscriptionNavigationService>().navigateToSubscription(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: AppColors.black40,
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(AssetsCatalog.lightning),
            const SizedBox(width: 4.0),
            Text(
              S.current.commonPremium,
              style: styles?.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.5,
                color: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
