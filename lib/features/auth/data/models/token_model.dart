import 'package:json_annotation/json_annotation.dart';

part 'token_model.g.dart';

@JsonSerializable(explicitToJson: true, includeIfNull: false, fieldRename: FieldRename.snake)
class TokenModel {
  final bool requireChallenge;
  final String accessToken;
  final String refreshToken;
  final String? tokenType;

  TokenModel({
    this.requireChallenge = false,
    required this.accessToken,
    required this.refreshToken,
    this.tokenType,
  });

  factory TokenModel.fromJson(Map<String, dynamic> json) => _$TokenModelFromJson(json);
  Map<String, dynamic> toJson() => _$TokenModelToJson(this);

  static TokenModel fromJsonModel(Object? json) => TokenModel.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(TokenModel e) => e.toJson();
}
