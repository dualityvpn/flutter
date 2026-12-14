import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ExcludeAllRow extends StatelessWidget {
  final Color textColor;
  const ExcludeAllRow({
    super.key,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8.0,
        children: [
          SvgPicture.asset(
            AssetsCatalog.exclude,
            width: 24.0,
            height: 20.0,
          ),

          Text(
            S.current.customRoutingMainServerExcludeAllTitle,
            style: styles?.bodyMedium.copyWith(color: textColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
