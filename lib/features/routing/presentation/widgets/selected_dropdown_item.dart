import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_multi_formatter/formatters/phone_input_formatter.dart';
import 'package:flutter_multi_formatter/widgets/country_flag.dart';

class SelectedDropdownItem extends StatelessWidget {
  final String countryCode;
  const SelectedDropdownItem({
    super.key,
    required this.countryCode,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;

    return Row(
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
          PhoneCodes.getPhoneCountryDataByCountryCode(countryCode)?.country ?? '',
          style: styles?.titleMedium.copyWith(
            color: AppColors.black,
            fontWeight: FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
