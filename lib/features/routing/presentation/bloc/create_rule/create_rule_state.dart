part of 'create_rule_bloc.dart';

@freezed
sealed class CreateRuleState with _$CreateRuleState {
  const factory CreateRuleState.initial({
    @Default(false) bool isLoading,
    @Default(true) bool showInfoCard,
    @Default([]) List<RemoteVpnServerEntity> servers,
    @Default({}) Map<String, List<String>> routes,
    final ConfigRequestEntity? configEntity,
    @Default(true) bool withBypassField,
    @Default(true) bool withDirectionsFields,
    final Failure? failure,
    final String? directionFrom,
    @Default(true) bool showMessage,
    @Default(false) bool isEditing,
    @Default("") String ruleName,
    @Default(false) bool navigateToRuleList,
    final UnmodifiableMapView<String, String>? selectedDirections,
  }) = _Initial;
}

extension CreateRuleStateX on CreateRuleState {
  Set<String> get allBypases {
    final Set<String> bypasses = <String>{};
    for (var key in routes.keys) {
      final String? bypass = routes[key]?.firstWhereOrNull((value) => value == directOut);
      if (bypass?.isNotEmpty ?? false) {
        bypasses.add(key);
      }
    }

    return bypasses;
  }

  Set<String> get availableBypases {
    final Set<String> currentBypasses = <String>{};
    final Map<String, String> geo = configEntity?.routing?.geo ?? {};
    for (var key in geo.keys) {
      if (geo[key] == directOut) {
        currentBypasses.add(key);
      }
    }

    return allBypases.difference(currentBypasses);
  }

  Set<String> get directionsFrom {
    if (configEntity?.server == null) {
      return {};
    }
    final Set<String> directions = <String>{};
    for (var key in routes.keys) {
      if (routes[key]!.any((e) => e != directOut && e != configEntity!.server.countryCode)) {
        directions.add(key);
      }
    }

    return directions;
  }

  Set<String> get directionsTo {
    if (configEntity?.server == null || (directionFrom?.isEmpty ?? true)) {
      return {};
    }
    return routes[directionFrom]?.where((e) => e != directOut && e != configEntity!.server.countryCode).toSet() ?? {};
  }

  Set<String> get availableDirections {
    final Set<String> currentDirections = <String>{};
    final Map<String, String> geo = configEntity?.routing?.geo ?? {};
    for (var key in geo.keys) {
      if (geo[key] != directOut) {
        currentDirections.add(key);
      }
    }

    return directionsFrom.difference(currentDirections);
  }
}
