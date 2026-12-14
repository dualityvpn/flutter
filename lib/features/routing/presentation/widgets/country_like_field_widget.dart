import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/features/routing/presentation/widgets/country_row_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';

class CountryLikeFieldWidget extends StatelessWidget {
  final String countryCode;
  final Widget? suffixIcon;

  const CountryLikeFieldWidget({
    super.key,
    required this.countryCode,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final String countryName = PhoneCodes.getPhoneCountryDataByCountryCode(countryCode)?.country ?? '';

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(),
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
      ),
      child: suffixIcon == null
          ? CountryRowContent(
              countryCode: countryCode,
              countryName: countryName,
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: CountryRowContent(
                    countryCode: countryCode,
                    countryName: countryName,
                  ),
                ),
                suffixIcon!,
              ],
            ),
    );
  }
}
