import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

class TextLabel extends StatelessWidget {
  final String text;

  const TextLabel({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: styles?.titleMedium.copyWith(color: AppColors.white),
        textAlign: TextAlign.start,
      ),
    );
  }
}
