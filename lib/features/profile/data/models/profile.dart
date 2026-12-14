import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/profile/data/models/user_type.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:json_annotation/json_annotation.dart';

part 'profile.g.dart';

@JsonSerializable(
  explicitToJson: true,
  includeIfNull: false,
  fieldRename: FieldRename.snake,
)
class Profile {
  final String userId;
  final String email;
  final bool isVerified;
  @JsonKey(
    unknownEnumValue: UserType.customer,
    defaultValue: UserType.customer,
  )
  final UserType type;
  final UserStatus status;

  Profile({
    required this.userId,
    required this.email,
    required this.isVerified,
    required this.type,
    required this.status,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);
  Map<String, dynamic> toJson() => _$ProfileToJson(this);

  static Profile fromJsonModel(Object? json) => Profile.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(Profile e) => e.toJson();
}

extension ProfileX on Profile {
  ProfileEntity toEntity() => ProfileEntity(
    userId: userId,
    email: email,
    isVerified: isVerified,
    type: type,
    status: status,
    accessLevelId: null,
  );
}
