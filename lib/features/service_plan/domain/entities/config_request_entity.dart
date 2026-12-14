import 'package:duality/core/enums/routing_mode.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/data/models/routing.dart';
import 'package:duality/features/service_plan/domain/entities/routing_entity.dart';
import 'package:equatable/equatable.dart';

class ConfigRequestEntity extends Equatable {
  final RemoteVpnServerEntity server;
  final RoutingEntity? routing;
  final List<String> dns;

  const ConfigRequestEntity({
    required this.server,
    this.routing,
    this.dns = const [],
  });

  factory ConfigRequestEntity.fromServer(RemoteVpnServerEntity server) => ConfigRequestEntity(server: server);

  @override
  List<Object?> get props => [
    server,
    routing,
    dns,
  ];

  ConfigRequest toModel() => ConfigRequest(
    groupId: server.id,
    routing: routing?.toModel() ?? const Routing(mode: RoutingMode.inclusive),
    dns: dns,
  );

  ConfigRequestEntity copyWith({
    RemoteVpnServerEntity? server,
    RoutingEntity? routing,
    List<String>? dns,
  }) {
    RoutingEntity? currentRouting;
    if ((this.routing?.mode.isExclusive ?? false) && server != null) {
      currentRouting = RoutingEntity(
        mode: RoutingMode.inclusive,
        geo: this.routing?.geo ?? {},
      );
    } else {
      currentRouting = this.routing;
    }
    if (server != null && routing == null) {
      final Map<String, String>? oldGeo = this.routing?.geo;
      final Map<String, String> newGeo = {};
      if (oldGeo != null) {
        for (var key in oldGeo.keys) {
          if (oldGeo[key] != server.countryCode) {
            newGeo[key] = oldGeo[key]!;
          }
        }
      }
      currentRouting = currentRouting?.copyWith(geo: newGeo);
    }
    return ConfigRequestEntity(
      server: server ?? this.server,
      routing: routing ?? currentRouting,
      dns: dns ?? this.dns,
    );
  }

  bool getExcludeVpnTraffic(String countryCode) {
    final String key = countryCode.toUpperCase();
    if (routing == null) {
      return false;
    }
    if (routing!.geo.isEmpty) {
      return false;
    }
    final String? value = routing!.geo[key];
    if (value == directOut) {
      return true;
    }
    return false;
  }

  static ConfigRequestEntity copyOrCreateFromServer({
    ConfigRequestEntity? configRequest,
    required RemoteVpnServerEntity server,
  }) => configRequest == null ? ConfigRequestEntity.fromServer(server) : configRequest.copyWith(server: server);
}
