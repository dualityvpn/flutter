import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/routing/presentation/widgets/country_dropdown_hint.dart';
import 'package:duality/features/routing/presentation/widgets/selected_dropdown_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class SelectCountryFormField extends StatefulWidget {
  final Set<String> countries;
  final String? prefixAsset;
  final String? hintText;
  final void Function(String countryCode)? onChanged;
  final String? Function(String?)? validator;
  final String? initialValue;

  const SelectCountryFormField({
    super.key,
    required this.countries,
    this.prefixAsset,
    this.hintText,
    this.onChanged,
    this.validator,
    this.initialValue,
  });

  @override
  State<SelectCountryFormField> createState() => _SelectCountryFormFieldState();
}

class _SelectCountryFormFieldState extends State<SelectCountryFormField> {
  late final ValueNotifier<String?> valueListenable;

  @override
  void initState() {
    super.initState();
    valueListenable = ValueNotifier(widget.initialValue);
  }

  @override
  Widget build(BuildContext context) => DropdownButtonFormField2<String>(
    isExpanded: true,
    decoration: InputDecoration(
      contentPadding: const EdgeInsets.symmetric(
        vertical: 13.0,
        horizontal: 16.0,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
      ),
    ),
    hint: ValueListenableBuilder(
      valueListenable: valueListenable,
      builder: (context, value, child) {
        if (value == null) {
          return CountryDropdownHint(
            imageAsset: widget.prefixAsset,
            hintText: widget.hintText,
          );
        }

        return SelectedDropdownItem(countryCode: value);
      },
    ),
    items: widget.countries
        .map(
          (item) => DropdownItem<String>(
            value: item,
            child: SelectedDropdownItem(countryCode: item),
          ),
        )
        .toList(),
    selectedItemBuilder: (context) => widget.countries
        .map(
          (countryCode) => SelectedDropdownItem(countryCode: countryCode),
        )
        .toList(),
    valueListenable: valueListenable,
    validator: widget.validator,
    onChanged: (value) {
      valueListenable.value = value;
      if (value != null) {
        widget.onChanged?.call(value);
      }
    },
    iconStyleData: IconStyleData(
      icon: Padding(
        padding: const EdgeInsetsDirectional.only(end: 3.5),
        child: SvgPicture.asset(
          alignment: Alignment.center,
          AssetsCatalog.arrowDown,
          colorFilter: const ColorFilter.mode(AppColors.gray, BlendMode.srcIn),
        ),
      ),
    ),
    dropdownStyleData: DropdownStyleData(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
        color: AppColors.white,
      ),
    ),
    menuItemStyleData: const MenuItemStyleData(
      useDecorationHorizontalPadding: true,
    ),
  );
}
