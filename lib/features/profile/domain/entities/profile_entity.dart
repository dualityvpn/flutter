import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/profile/data/models/user_type.dart';
import 'package:equatable/equatable.dart';

class ProfileEntity extends Equatable {
  final String userId;
  final String email;
  final bool isVerified;
  final UserType type;
  final UserStatus status;
  final AccessLevel? accessLevelId;

  const ProfileEntity({
    required this.userId,
    required this.email,
    required this.isVerified,
    required this.type,
    required this.status,
    this.accessLevelId,
  });

  ProfileEntity copyWith({
    String? userId,
    String? email,
    bool? isVerified,
    UserType? type,
    UserStatus? status,
    AccessLevel? accessLevelId,
  }) => ProfileEntity(
    userId: userId ?? this.userId,
    email: email ?? this.email,
    isVerified: isVerified ?? this.isVerified,
    type: type ?? this.type,
    status: status ?? this.status,
    accessLevelId: accessLevelId ?? this.accessLevelId,
  );

  @override
  List<Object?> get props => [
    userId,
    email,
    isVerified,
    type,
    status,
    accessLevelId,
  ];
}
