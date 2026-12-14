import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/shared/presentation/widgets/icon_row_item.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

class RoutingCard extends StatelessWidget {
  final Color backgroundColor;
  final Color? iconColor;
  final Color? titleColor;

  const RoutingCard({
    super.key,
    this.backgroundColor = AppColors.cardGray40,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
        color: backgroundColor,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 26.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            S.current.networkCustomRoutingDescription,
            style: styles?.titleMedium.copyWith(color: titleColor),
          ),
          const SizedBox(height: 24.0),
          IconRowItem(
            asset: AssetsCatalog.languageCircle,
            title: S.current.routingEmptyStateFeature1Title,
            subtitle: S.current.routingOnboardingExcludeCountriesDescription,
            iconColor: iconColor,
            titleColor: titleColor,
          ),
          const SizedBox(height: 40.0),
          IconRowItem(
            asset: AssetsCatalog.share,
            title: S.current.routingEmptyStateFeature2Title,
            subtitle: S.current.routingOnboardingDirectTrafficDescription,
            iconColor: iconColor,
            titleColor: titleColor,
          ),
          const SizedBox(height: 40.0),
          IconRowItem(
            asset: AssetsCatalog.settings,
            title: S.current.routingOnboardingExcludeEverythingTitle,
            subtitle: S.current.routingOnboardingExcludeEverythingDescription,
            iconColor: iconColor,
            titleColor: titleColor,
          ),
        ],
      ),
    );
  }
}
