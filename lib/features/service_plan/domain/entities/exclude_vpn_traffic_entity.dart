import 'package:equatable/equatable.dart';

class ExcludeVpnTrafficEntity extends Equatable {
  final bool excludeVpnTraffic;
  final String countryCode;

  const ExcludeVpnTrafficEntity({
    required this.excludeVpnTraffic,
    required this.countryCode,
  });

  @override
  List<Object?> get props => [
    excludeVpnTraffic,
    countryCode,
  ];
}
