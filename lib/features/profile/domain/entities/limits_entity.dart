import 'package:duality/features/profile/data/models/limit.dart';
import 'package:equatable/equatable.dart';

class LimitsEntity extends Equatable {
  final bool isOnline;
  final bool isSuspended;
  final Limit limits;

  const LimitsEntity({
    required this.isOnline,
    required this.isSuspended,
    required this.limits,
  });

  @override
  List<Object?> get props => [
    isOnline,
    isSuspended,
    limits,
  ];
}
