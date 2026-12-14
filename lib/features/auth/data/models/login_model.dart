import 'package:json_annotation/json_annotation.dart';

part 'login_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class LoginModel {
  final String grandType;
  final String username;
  final String password;
  final String scope;
  final String? clientId;
  final String? clientSecret;

  LoginModel({
    this.grandType = 'password',
    required this.username,
    required this.password,
    this.scope = '',
    this.clientId,
    this.clientSecret,
  });

  factory LoginModel.fromJson(Map<String, dynamic> json) => _$LoginModelFromJson(json);
  Map<String, dynamic> toJson() => _$LoginModelToJson(this);
}
