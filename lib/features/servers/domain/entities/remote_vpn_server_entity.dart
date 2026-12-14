import 'package:duality/features/servers/data/models/remote_vpn_server.dart';
import 'package:equatable/equatable.dart';

class RemoteVpnServerEntity extends Equatable {
  final String id;
  final String countryCode;
  final bool isPremium;

  const RemoteVpnServerEntity({
    required this.id,
    required this.countryCode,
    required this.isPremium,
  });

  RemoteVpnServer toModel() => RemoteVpnServer(
    id: id,
    countryCode: countryCode,
    isPremium: isPremium,
  );

  RemoteVpnServerEntity copyWith({
    String? countryCode,
    bool? isPremium,
  }) => RemoteVpnServerEntity(
    id: id,
    countryCode: countryCode ?? this.countryCode,
    isPremium: isPremium ?? this.isPremium,
  );

  @override
  List<Object?> get props => [
    id,
    countryCode,
    isPremium,
  ];
}
