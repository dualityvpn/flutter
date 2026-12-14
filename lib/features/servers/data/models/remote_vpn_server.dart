import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:json_annotation/json_annotation.dart';

part 'remote_vpn_server.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class RemoteVpnServer {
  final String id;
  final String countryCode;
  final bool isPremium;

  RemoteVpnServer({
    required this.id,
    required this.countryCode,
    required this.isPremium,
  });

  factory RemoteVpnServer.fromJson(Map<String, dynamic> json) => _$RemoteVpnServerFromJson(json);
  Map<String, dynamic> toJson() => _$RemoteVpnServerToJson(this);

  static RemoteVpnServer fromJsonModel(Object? json) => RemoteVpnServer.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(RemoteVpnServer e) => e.toJson();
}

extension RemoteVPNServerX on RemoteVpnServer {
  RemoteVpnServerEntity toEntity() => RemoteVpnServerEntity(
    id: id,
    countryCode: countryCode,
    isPremium: isPremium,
  );
}
