import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/custom_radio_button.dart';
import 'package:duality/features/subscriptions/presentation/widgets/ul_text_widget.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/widgets.dart';

class SubscriptionCardWidget extends StatelessWidget {
  final bool isSelected;
  final String name;
  final String price;
  final List<String> features;
  final VoidCallback onPressed;

  const SubscriptionCardWidget({
    super.key,
    required this.isSelected,
    required this.name,
    required this.price,
    required this.features,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
          border: Border.all(color: AppColors.gray),
          color: isSelected ? AppColors.inactiveGray : null,
        ),
        child: Column(
          // mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: CustomRadioButton(isSelected: isSelected),
            ),
            Text(
              name,
              style: styles?.titleMedium,
            ),
            const SizedBox(height: 24.0),
            Text(
              price,
              style: styles?.titleLarge.copyWith(
                fontSize: 24.0,
                height: 1,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              S.current.subscriptionsMonthlyLabel,
              style: styles?.bodyMedium,
            ),
            const SizedBox(height: 24.0),
            ...features.map((f) => UlTextWidget(text: f)),
          ],
        ),
      ),
    );
  }
}
