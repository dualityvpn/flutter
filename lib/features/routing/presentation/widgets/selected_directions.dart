import 'dart:collection';

import 'package:duality/features/routing/presentation/widgets/directions_widget.dart';
import 'package:flutter/widgets.dart';

class SelectedDirections extends StatelessWidget {
  final UnmodifiableMapView<String, String> directions;
  final Set<String> availableDirections;
  final Set<String> directionsFrom;
  final Set<String> directionsTo;
  final void Function({
    required String countryCodeFrom,
    required String countryCodeTo,
  })
  onDelete;
  final void Function({
    required String newCountry,
    required String oldCountry,
  })
  selectDirectionFrom;
  final void Function({
    required String newCountry,
    required String oldCountry,
  })
  selectDirectionTo;

  const SelectedDirections({
    super.key,
    required this.directions,
    required this.availableDirections,
    required this.directionsFrom,
    required this.directionsTo,
    required this.onDelete,
    required this.selectDirectionFrom,
    required this.selectDirectionTo,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: directions.keys.map(
        (countryCodeFrom) {
          final String countryCodeTo = directions[countryCodeFrom]!;

          return DirectionsWidget(
            countryCodeFrom: countryCodeFrom,
            countryCodeTo: countryCodeTo,
            availableDirections: availableDirections,
            selectDirectionFrom: (newCountry) => selectDirectionFrom(
              newCountry: newCountry,
              oldCountry: countryCodeFrom,
            ),
            selectDirectionTo: (newCountry) => selectDirectionTo(
              newCountry: newCountry,
              oldCountry: countryCodeTo,
            ),
            onDelete: () => onDelete(
              countryCodeFrom: countryCodeFrom,
              countryCodeTo: countryCodeTo,
            ),
            directionsFrom: directionsFrom,
            directionsTo: directionsTo,
          );
        },
      ).toList(),
    );
  }
}
