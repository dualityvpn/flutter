import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';

class BypassRow extends StatelessWidget {
  final String countryCode;
  final Color textColor;

  const BypassRow({
    super.key,
    required this.countryCode,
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
          CountryFlag(
            countryId: countryCode,
            width: 24.0,
            height: 20.0,
            borderRadius: 4.0,
          ),
          Text(
            PhoneCodes.getPhoneCountryDataByCountryCode(countryCode)?.country ?? '',
            style: styles?.bodyMedium.copyWith(color: textColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
