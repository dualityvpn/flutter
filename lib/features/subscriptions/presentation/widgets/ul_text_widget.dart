import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/widgets.dart';

class UlTextWidget extends StatelessWidget {
  final String text;

  const UlTextWidget({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Row(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8.0),
          child: Container(
            width: 6.0,
            height: 6.0,
            decoration: const BoxDecoration(
              color: AppColors.black,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Flexible(
          child: Text(
            text,
            style: styles?.bodySmall,
          ),
        ),
      ],
    );
  }
}
