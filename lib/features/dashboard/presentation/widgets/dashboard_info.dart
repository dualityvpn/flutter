import 'dart:ui';

import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/shared/presentation/widgets/icon_row_item.dart';
import 'package:duality/generated/l10n.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter/material.dart';

class DashboardInfo extends StatelessWidget {
  final TextStyle? titleTextStyle;
  final TextStyle? subtitleTextStyle;
  final String? title;
  final Color? backgroundColor;
  final Color? iconColor;

  const DashboardInfo({
    super.key,
    this.titleTextStyle,
    this.subtitleTextStyle,
    this.title,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return ClipRRect(
      borderRadius: BorderRadiusGeometry.circular(AppThemes.borderRadiusValue),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 14,
          sigmaY: 14,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 26.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: backgroundColor ?? AppColors.elevatedButtonColor,
          ),
          child: Column(
            children: [
              Text(
                title ?? S.current.notificationRecommendationTitle,
                style:
                    titleTextStyle ??
                    styles?.titleMedium.copyWith(
                      color: AppColors.white,
                    ),
              ),
              const SizedBox(height: 24.0),
              IconRowItem(
                asset: AssetsCatalog.iphone,
                title: S.current.routingCustomRoutingTailorVPNMonitorTrafficTitle,
                subtitle: S.current.routingCustomRoutingTailorVPNMonitorTrafficDescription,
                titleTextStyle: titleTextStyle,
                subtitleTextStyle: subtitleTextStyle,
                iconColor: iconColor,
              ),
              const SizedBox(height: 32.0),
              IconRowItem(
                asset: AssetsCatalog.bell,
                title: S.current.routingCustomRoutingTailorVPNInstantlyTitle,
                subtitle: S.current.routingCustomRoutingTailorVPNInstantlyDescription,
                titleTextStyle: titleTextStyle,
                subtitleTextStyle: subtitleTextStyle,
                iconColor: iconColor,
              ),
              const SizedBox(height: 32.0),
              IconRowItem(
                asset: AssetsCatalog.mail,
                title: S.current.routingCustomRoutingTailorVPNUpdatesTitle,
                subtitle: S.current.routingCustomRoutingTailorVPNUpdatesDescription,
                titleTextStyle: titleTextStyle,
                subtitleTextStyle: subtitleTextStyle,
                iconColor: iconColor,
              ),
              const SizedBox(height: 32.0),
              IconRowItem(
                asset: AssetsCatalog.coupon,
                // Free welcome bonus, from duality-config
                // (plans.json plans.free.welcomeGb).
                title: S.current.routingCustomRoutingTailorVPNGiftTitle(ConfigFreePlan.welcomeGb),
                subtitle: S.current.routingCustomRoutingTailorVPNGiftDescription,
                titleTextStyle: titleTextStyle,
                subtitleTextStyle: subtitleTextStyle,
                iconColor: iconColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
