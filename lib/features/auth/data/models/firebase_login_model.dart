import 'package:json_annotation/json_annotation.dart';

part 'firebase_login_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class FirebaseLoginModel {
  final String idToken;
  final String fingerprint;
  final String? referralCode;
  final String? referrerUserId;

  FirebaseLoginModel({
    required this.idToken,
    required this.fingerprint,
    this.referralCode,
    this.referrerUserId,
  });

  factory FirebaseLoginModel.fromJson(Map<String, dynamic> json) =>
      _$FirebaseLoginModelFromJson(json);
  Map<String, dynamic> toJson() => _$FirebaseLoginModelToJson(this);
}
