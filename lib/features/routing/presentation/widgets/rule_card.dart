import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/widgets/bypass_row.dart';
import 'package:duality/features/routing/presentation/widgets/direction_row.dart';
import 'package:duality/features/routing/presentation/widgets/exclude_all_row.dart';
import 'package:duality/features/routing/presentation/widgets/rule_index.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';

class RuleCard extends StatelessWidget {
  final RuleEntity rule;
  final Widget? badge;
  final Color backgroundColor;
  final Color foregroundColor;

  const RuleCard({
    super.key,
    required this.rule,
    this.badge,
    this.backgroundColor = AppColors.inactiveGray,
    this.foregroundColor = AppColors.textBlack,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8.0,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16.0,
                  children: [
                    RuleIndex(index: rule.index),
                    Text(
                      rule.name ?? S.current.routingUnnamedRule,
                      style: styles?.titleMedium.copyWith(
                        fontWeight: FontWeight.normal,
                        color: foregroundColor,
                      ),
                    ),
                  ],
                ),
              ),
              ?badge,
            ],
          ),
          const SizedBox(height: 20.0),
          Text(
            S.current.customRoutingMainServerTitle,
            style: styles?.titleMedium.copyWith(color: foregroundColor),
          ),
          const SizedBox(height: 4.0),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8.0,
            children: [
              CountryFlag(
                countryId: rule.server.countryCode,
                width: 24.0,
                height: 20.0,
                borderRadius: 4.0,
              ),
              Text(
                PhoneCodes.getPhoneCountryDataByCountryCode(rule.server.countryCode)?.country ?? '',
                style: styles?.bodyMedium.copyWith(color: foregroundColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          if (rule.routing?.bypasses.isNotEmpty ?? false) ...[
            Text(
              S.current.customRoutingBypassTitle,
              style: styles?.titleMedium.copyWith(color: foregroundColor),
            ),
            const SizedBox(height: 4.0),
            ...rule.routing!.bypasses.map(
              (countryCode) => BypassRow(
                countryCode: countryCode,
                textColor: foregroundColor,
              ),
            ),
            const SizedBox(height: 8.0),
          ],
          if (rule.routing?.mode.isExclusive ?? false) ...[
            Text(
              S.current.customRoutingBypassTitle,
              style: styles?.titleMedium.copyWith(color: foregroundColor),
            ),
            const SizedBox(height: 4.0),
            ExcludeAllRow(textColor: foregroundColor),
            const SizedBox(height: 8.0),
          ],
          if (rule.routing?.directions.isNotEmpty ?? false) ...[
            Text(
              S.current.customRoutingDirectionTitle,
              style: styles?.titleMedium.copyWith(color: foregroundColor),
            ),
            const SizedBox(height: 4.0),
            ...rule.routing!.directions.keys.map(
              (countryCode) => DirectionRow(
                countryCodeFrom: countryCode,
                countryCodeTo: rule.routing!.directions[countryCode]!,
                textColor: foregroundColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
