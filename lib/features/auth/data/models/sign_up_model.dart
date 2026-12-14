import 'package:duality/features/auth/data/models/device.dart';
import 'package:json_annotation/json_annotation.dart';

part 'sign_up_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class SignUpModel {
  final String email;
  final String password;
  final String? firstName;
  final String? lastName;
  final bool isAcceptedPrivacyPolicy;
  final bool isAcceptedTos;
  final Device? device;
  final String? referralCode;
  final String? referrerUserId;

  SignUpModel({
    required this.email,
    required this.password,
    this.firstName,
    this.lastName,
    required this.device,
    this.isAcceptedPrivacyPolicy = true,
    this.isAcceptedTos = true,
    this.referralCode,
    this.referrerUserId,
  });

  factory SignUpModel.fromJson(Map<String, dynamic> json) => _$SignUpModelFromJson(json);
  Map<String, dynamic> toJson() => _$SignUpModelToJson(this);
}
