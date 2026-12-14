import 'dart:ui';

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/widgets/rule_card.dart';
import 'package:duality/features/shared/presentation/widgets/custom_button.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

class RuleSettings extends StatelessWidget {
  final RuleEntity rule;

  const RuleSettings({
    super.key,
    required this.rule,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => context.pushNamed(
            AppRoutes.servers.name,
            extra: rule,
          ),
          child: ClipRRect(
            borderRadius: BorderRadiusGeometry.circular(AppThemes.borderRadiusValue),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 14,
                sigmaY: 14,
              ),
              child: RuleCard(
                rule: rule,
                backgroundColor: AppColors.elevatedButtonColor,
                foregroundColor: AppColors.white,
                badge: TextBadge(
                  title: S.of(context).dashboardButtonTitleChange,
                  backgroundColor: AppColors.black,
                  foregraundColor: AppColors.white,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4.0),
        CustomButton(
          onPressed: () => context.pushNamed(
            AppRoutes.rules.name,
            extra: rule,
          ),
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Flexible(
                child: Row(
                  spacing: 8.0,
                  children: [
                    SvgPicture.asset(AssetsCatalog.share),
                    Text(
                      S.current.routingRoutingTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SvgPicture.asset(AssetsCatalog.circleRightArrow, matchTextDirection: true),
            ],
          ),
        ),
        const SizedBox(height: 4.0),
        CustomButton(
          onPressed: () => context.pushNamed(
            AppRoutes.createRule.name,
            extra: rule,
          ),
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Flexible(
                child: Row(
                  spacing: 8.0,
                  children: [
                    const Icon(
                      Icons.settings,
                      color: AppColors.white,
                    ),
                    Text(
                      S.current.dashboardButtonTitleSettings,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SvgPicture.asset(AssetsCatalog.circleRightArrow, matchTextDirection: true),
            ],
          ),
        ),
      ],
    );
  }
}
