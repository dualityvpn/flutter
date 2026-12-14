import 'package:duality/core/enums/routing_mode.dart';
import 'package:duality/features/service_plan/data/models/routing.dart';
import 'package:duality/features/service_plan/domain/entities/exclude_vpn_traffic_entity.dart';
import 'package:equatable/equatable.dart';

const String directOut = "direct_out";

class RoutingEntity extends Equatable {
  final RoutingMode mode;
  final Map<String, String> geo;

  const RoutingEntity({
    required this.mode,
    required this.geo,
  });

  factory RoutingEntity.fromExcludeVpnTraffic(ExcludeVpnTrafficEntity params) => RoutingEntity(
    mode: RoutingMode.inclusive,
    geo: !params.excludeVpnTraffic ? {} : {params.countryCode.toUpperCase(): directOut},
  );

  @override
  List<Object?> get props => [
    mode,
    geo,
  ];

  Routing toModel() => Routing(
    mode: mode,
    geo: geo,
  );

  RoutingEntity copyWith({
    RoutingMode? mode,
    Map<String, String>? geo,
    ExcludeVpnTrafficEntity? excludeVpnTrafficEntity,
    String? bypass,
    (String, String)? direction,
  }) {
    Map<String, String>? newGeoMap;
    final Map<String, String> newGeo = excludeVpnTrafficEntity == null
        ? (geo ?? this.geo)
        : _geoFromExcludeVpnTrafficEntity(
            currentGeo: Map.of(this.geo),
            excludeVpnTrafficEntity: excludeVpnTrafficEntity,
          );
    if (bypass?.isNotEmpty ?? false) {
      newGeoMap = <String, String>{};
      for (var key in newGeo.keys) {
        if (key == bypass) {
          newGeoMap[bypass!] = directOut;
        } else {
          newGeoMap[key] = newGeo[key]!;
        }
      }
      newGeoMap[bypass!] = directOut;
    }
    if (direction != null) {
      final (String k, String v) = direction;
      newGeoMap = <String, String>{};
      for (var key in newGeo.keys) {
        if (key == k) {
          newGeoMap[k] = v;
        } else {
          newGeoMap[key] = newGeo[key]!;
        }
      }
      newGeoMap[k] = v;
    }
    return RoutingEntity(
      mode: mode ?? this.mode,
      geo: newGeoMap ?? newGeo,
    );
  }

  Map<String, String> _geoFromExcludeVpnTrafficEntity({
    required Map<String, String> currentGeo,
    required ExcludeVpnTrafficEntity excludeVpnTrafficEntity,
  }) {
    final String mapKey = excludeVpnTrafficEntity.countryCode.toUpperCase();
    if (!excludeVpnTrafficEntity.excludeVpnTraffic) {
      if (currentGeo.containsKey(mapKey)) {
        currentGeo.remove(mapKey);
      }
      return currentGeo;
    }
    currentGeo[mapKey] = directOut;
    return currentGeo;
  }

  Set<String> get bypasses {
    final List<String> result = [];
    for (var k in geo.keys) {
      if (geo[k] == directOut) {
        result.add(k);
      }
    }
    return result.toSet();
  }

  Map<String, String> get directions {
    final Map<String, String> result = <String, String>{};
    for (var k in geo.keys) {
      if (geo[k] != directOut && geo[k] != null) {
        result[k] = geo[k]!;
      }
    }
    return result;
  }
}
