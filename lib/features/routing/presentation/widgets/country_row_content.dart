import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';

class CountryRowContent extends StatelessWidget {
  final String countryName;
  final String countryCode;

  const CountryRowContent({
    super.key,
    required this.countryName,
    required this.countryCode,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 15.0),
      child: Row(
        spacing: 16.0,
        children: [
          SizedBox(
            width: 24.0,
            height: 20,
            child: Center(
              child: CountryFlag(countryId: countryCode),
            ),
          ),
          Text(
            countryName,
            style: styles?.titleMedium.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
