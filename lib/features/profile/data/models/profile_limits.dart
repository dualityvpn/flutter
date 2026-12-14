import 'package:duality/features/profile/data/models/limit.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:json_annotation/json_annotation.dart';

part 'profile_limits.g.dart';

@JsonSerializable(explicitToJson: true, includeIfNull: false, fieldRename: FieldRename.snake)
class ProfileLimits {
  final bool isOnline;
  final bool isSuspended;
  final Limit limits;

  ProfileLimits({
    required this.isOnline,
    required this.isSuspended,
    required this.limits,
  });

  factory ProfileLimits.fromJson(Map<String, dynamic> json) => _$ProfileLimitsFromJson(json);
  Map<String, dynamic> toJson() => _$ProfileLimitsToJson(this);

  static ProfileLimits fromJsonModel(Object? json) => ProfileLimits.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(ProfileLimits e) => e.toJson();
}

extension ProfileLimitsX on ProfileLimits {
  LimitsEntity toEntity() => LimitsEntity(
    isOnline: isOnline,
    isSuspended: isSuspended,
    limits: limits,
  );
}
