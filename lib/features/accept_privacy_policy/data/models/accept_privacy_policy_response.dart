import 'package:json_annotation/json_annotation.dart';

part 'accept_privacy_policy_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class AcceptPrivacyPolicyResponse {
  final bool isAcceptedTos;
  final bool isAcceptedPrivacyPolicy;

  AcceptPrivacyPolicyResponse({
    required this.isAcceptedTos,
    required this.isAcceptedPrivacyPolicy,
  });

  factory AcceptPrivacyPolicyResponse.fromJson(Map<String, dynamic> json) =>
      _$AcceptPrivacyPolicyResponseFromJson(json);
  Map<String, dynamic> toJson() => _$AcceptPrivacyPolicyResponseToJson(this);
  static AcceptPrivacyPolicyResponse fromJsonModel(Object? json) =>
      AcceptPrivacyPolicyResponse.fromJson(json as Map<String, dynamic>);
}
