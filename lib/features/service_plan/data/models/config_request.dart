import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/data/models/routing.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:json_annotation/json_annotation.dart';

part 'config_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ConfigRequest {
  final String groupId;
  final Routing routing;
  final List<String> dns;

  ConfigRequest({
    required this.groupId,
    required this.routing,
    this.dns = const [],
  });

  factory ConfigRequest.fromJson(Map<String, dynamic> json) => _$ConfigRequestFromJson(json);
  Map<String, dynamic> toJson() => _$ConfigRequestToJson(this);
}

extension ConfigRequestX on ConfigRequest {
  ConfigRequestEntity toEntity({
    required String countryCode,
    required bool isPremium,
  }) => ConfigRequestEntity(
    server: RemoteVpnServerEntity(
      id: groupId,
      countryCode: countryCode,
      isPremium: isPremium,
    ),
    routing: routing.toEntity(),
    dns: dns,
  );
}
