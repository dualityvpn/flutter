import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/core/ui/custom_icon.dart';
import 'package:duality/features/routing/presentation/widgets/select_country_form_field.dart';
import 'package:flutter/material.dart';

class DirectionsWidget extends StatelessWidget {
  final String countryCodeFrom;
  final String countryCodeTo;
  final VoidCallback? onDelete;
  final Set<String> availableDirections;
  final Set<String> directionsFrom;
  final Set<String> directionsTo;
  final void Function(String)? selectDirectionFrom;
  final void Function(String)? selectDirectionTo;

  const DirectionsWidget({
    super.key,
    required this.countryCodeFrom,
    required this.countryCodeTo,
    required this.availableDirections,
    required this.directionsFrom,
    required this.directionsTo,
    required this.selectDirectionFrom,
    required this.selectDirectionTo,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final Set<String> availableDirectionsFrom = {countryCodeFrom, ...directionsFrom};
    final Set<String> availableDirectionsTo = {countryCodeTo, ...directionsTo};
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: IntrinsicHeight(
        child: Row(
          spacing: 8.0,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                spacing: 8.0,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectCountryFormField(
                    key: ValueKey("from:$countryCodeFrom"),
                    prefixAsset: AssetsCatalog.location,
                    countries: availableDirectionsFrom,
                    onChanged: selectDirectionFrom,
                    initialValue: countryCodeFrom,
                  ),
                  SelectCountryFormField(
                    key: ValueKey("to:$countryCodeTo"),
                    prefixAsset: AssetsCatalog.location,
                    countries: availableDirectionsTo,
                    onChanged: selectDirectionTo,
                    initialValue: countryCodeTo,
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onDelete,
              behavior: HitTestBehavior.translucent,
              child: Container(
                width: 50.0,
                decoration: BoxDecoration(
                  color: AppColors.black,
                  borderRadius: BorderRadius.circular(AppThemes.borderRadiusValue),
                ),
                child: const Center(
                  child: Icon(
                    CustomIcon.delete,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
