import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/widgets/rule_index.dart';
import 'package:duality/features/shared/presentation/widgets/custom_radio_button.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';

class RuleItem extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isSelected;
  final RuleEntity rule;

  const RuleItem({
    super.key,
    this.onPressed,
    required this.isSelected,
    required this.rule,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 40.0,
          children: [
            Flexible(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12.0,
                children: [
                  RuleIndex(index: rule.index),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 4.0,
                      children: [
                        Text(
                          rule.name ?? S.current.routingUnnamedRule,
                          style: styles?.titleMedium.copyWith(
                            fontWeight: FontWeight.normal,
                            color: AppColors.black,
                          ),
                        ),
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              text: S.current.routingCustomRoutingYourRulesMainServer,
                              children: [
                                TextSpan(
                                  text:
                                      PhoneCodes.getPhoneCountryDataByCountryCode(rule.server.countryCode)?.country ??
                                      '',
                                  style: const TextStyle(fontWeight: FontWeight.normal),
                                ),
                                const WidgetSpan(
                                  child: SizedBox(width: 16.0),
                                ),
                                if (rule.routing?.bypasses.isNotEmpty ?? false) ...[
                                  TextSpan(text: S.current.routingCustomRoutingYourRulesBypass),
                                  TextSpan(
                                    text: rule.routing?.bypasses
                                        .map((i) => PhoneCodes.getPhoneCountryDataByCountryCode(i)?.country ?? '')
                                        .join(', '),
                                    style: const TextStyle(fontWeight: FontWeight.normal),
                                  ),
                                ],
                                if (rule.routing?.mode.isExclusive ?? false)
                                  TextSpan(
                                    text: S.current.customRoutingMainServerExcludeAllTitle,
                                  ),
                              ],
                              style: styles?.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.gray,
                              ),
                            ),
                          ),
                        ),
                        if (rule.routing?.directions.isNotEmpty ?? false)
                          Text.rich(
                            TextSpan(
                              text: S.current.routingCustomRoutingYourRulesDirection,
                              children: [
                                TextSpan(
                                  text: rule.routing?.directions.keys
                                      .map(
                                        (i) => [
                                          PhoneCodes.getPhoneCountryDataByCountryCode(i)?.country ?? '',
                                          PhoneCodes.getPhoneCountryDataByCountryCode(
                                                rule.routing!.directions[i]!,
                                              )?.country ??
                                              '',
                                        ].join(" - "),
                                      )
                                      .join(", "),
                                  style: const TextStyle(fontWeight: FontWeight.normal),
                                ),
                              ],
                            ),
                            style: styles?.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.gray,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            CustomRadioButton(isSelected: isSelected),
          ],
        ),
      ),
    );
  }
}
