import 'package:json_annotation/json_annotation.dart';

part 'api_response_error.g.dart';

@JsonSerializable()
class ApiResponseError {
  final int code;
  final String title;
  final String? id;
  final String? detail;

  ApiResponseError({
    required this.code,
    required this.title,
    this.id,
    this.detail,
  });

  factory ApiResponseError.fromJson(Map<String, dynamic> json) => _$ApiResponseErrorFromJson(json);
  Map<String, dynamic> toJson() => _$ApiResponseErrorToJson(this);
}
