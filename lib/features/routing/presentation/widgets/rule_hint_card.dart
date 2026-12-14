import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class RuleHintCard extends StatelessWidget {
  final VoidCallback onClose;

  const RuleHintCard({
    super.key,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
      ),
      padding: const EdgeInsetsDirectional.only(start: 16.0, top: 4.0, end: 4.0, bottom: 16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                S.current.customRoutingFirstStepTitle.trimRight(),
                style: styles?.titleMedium.copyWith(color: AppColors.white),
              ),
              GestureDetector(
                onTap: onClose,
                behavior: HitTestBehavior.translucent,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: SvgPicture.asset(AssetsCatalog.close),
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 4.0,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12.0),
            child: Text(
              S.current.customRoutingFirstStepDescription,
              style: styles?.bodySmall.copyWith(color: AppColors.white),
            ),
          ),
        ],
      ),
    );
  }
}
