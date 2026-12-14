import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class RuleIndex extends StatelessWidget {
  final int index;

  const RuleIndex({
    super.key,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.gray,
        shape: BoxShape.circle,
      ),
      child: SizedBox(
        width: 24.0,
        height: 24.0,
        child: Center(
          child: Text(
            index.toString(),
            style: styles?.titleMedium.copyWith(color: AppColors.white),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
