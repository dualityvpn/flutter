import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';
import 'package:flutter_svg/svg.dart';

class DirectionRow extends StatelessWidget {
  final String countryCodeFrom;
  final String countryCodeTo;
  final Color textColor;

  const DirectionRow({
    super.key,
    required this.countryCodeFrom,
    required this.countryCodeTo,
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
            countryId: countryCodeFrom,
            width: 24.0,
            height: 20.0,
            borderRadius: 4.0,
          ),
          Flexible(
            child: Text(
              PhoneCodes.getPhoneCountryDataByCountryCode(countryCodeFrom)?.country ?? '',
              style: styles?.bodyMedium.copyWith(color: textColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SvgPicture.asset(AssetsCatalog.swap),
          CountryFlag(
            countryId: countryCodeTo,
            width: 24.0,
            height: 20.0,
            borderRadius: 4.0,
          ),
          Flexible(
            child: Text(
              PhoneCodes.getPhoneCountryDataByCountryCode(countryCodeTo)?.country ?? '',
              style: styles?.bodyMedium.copyWith(color: textColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
