import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/extensions/locale_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/shared/presentation/widgets/custom_radio_button.dart';
import 'package:flutter/material.dart';

class LanguageItem extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isSelected;
  final Locale locale;

  const LanguageItem({
    super.key,
    required this.onPressed,
    required this.isSelected,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                locale.languageByLocale(context),
                style: styles?.titleMedium.copyWith(
                  fontWeight: FontWeight.w400,
                  color: AppColors.black,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            CustomRadioButton(isSelected: isSelected),
          ],
        ),
      ),
    );
  }
}
