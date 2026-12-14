import 'package:equatable/equatable.dart';

class VpnConnectionEntity extends Equatable {
  final Duration duration;
  final num speed;
  final int ping;

  const VpnConnectionEntity({
    this.duration = Duration.zero,
    this.speed = 0,
    this.ping = 0,
  });

  @override
  List<Object?> get props => [
    duration,
    speed,
    ping,
  ];
}
