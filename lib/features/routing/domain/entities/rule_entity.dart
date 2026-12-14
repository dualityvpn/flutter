import 'package:duality/core/enums/routing_mode.dart';
import 'package:duality/features/routing/data/models/rule_model.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/data/models/routing.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/entities/routing_entity.dart';

class RuleEntity extends ConfigRequestEntity {
  final int index;
  final String? name;
  final bool isSelected;

  const RuleEntity({
    required this.index,
    this.name,
    required this.isSelected,
    required super.server,
    super.routing,
    super.dns,
  });

  @override
  List<Object?> get props => [
    ...super.props,
    index,
    name,
    isSelected,
  ];

  factory RuleEntity.fromConfigRequestEntity({
    required ConfigRequestEntity configRequest,
    String? name,
    required int index,
    required RemoteVpnServerEntity server,
  }) {
    return RuleEntity(
      index: index,
      name: name,
      isSelected: false,
      server: server,
      routing: configRequest.routing,
      dns: configRequest.dns,
    );
  }

  @override
  ConfigRequest toModel() => ConfigRequest(
    groupId: server.id,
    routing: routing?.toModel() ?? const Routing(mode: RoutingMode.inclusive),
    dns: dns,
  );

  RuleModel toRuleModel() => RuleModel(
    groupId: server.id,
    routing: routing?.toModel() ?? const Routing(mode: RoutingMode.inclusive),
    dns: dns,
    index: index,
    name: name,
    isSelected: isSelected,
  );

  @override
  RuleEntity copyWith({
    RemoteVpnServerEntity? server,
    RoutingEntity? routing,
    List<String>? dns,
    bool? isSelected,
    String? name,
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
    return RuleEntity(
      index: index,
      isSelected: isSelected ?? this.isSelected,
      server: server ?? this.server,
      dns: dns ?? this.dns,
      routing: routing ?? currentRouting,
      name: name ?? this.name,
    );
  }
}
