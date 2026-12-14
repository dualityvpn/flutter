import 'package:json_annotation/json_annotation.dart';

part 'user_status.g.dart';

enum AccessLevel {
  @JsonValue('basic')
  basic,
  @JsonValue('premium')
  premium,
}

@JsonSerializable(fieldRename: FieldRename.snake)
class UserStatus {
  final bool isPremium;
  final DateTime? activeUntil;
  final bool isLifetime;
  final AccessLevel? accessLevelId;

  UserStatus({
    required this.isPremium,
    this.activeUntil,
    required this.isLifetime,
    this.accessLevelId,
  });

  factory UserStatus.fromJson(Map<String, dynamic> json) =>
      _$UserStatusFromJson(json);
  Map<String, dynamic> toJson() => _$UserStatusToJson(this);
}
