import 'package:json_annotation/json_annotation.dart';

part 'touch_info.g.dart';

/// `location_info` of `GET /v1/client/connection/touch`: where the backend sees the request
/// coming from. Only the field the app reads is decoded.
@JsonSerializable(fieldRename: FieldRename.snake)
class TouchInfo {
  /// Two-letter ISO code, or `UNKNOWN` when the backend cannot resolve the address.
  final String countryCode;

  TouchInfo({
    required this.countryCode,
  });

  factory TouchInfo.fromJson(Map<String, dynamic> json) => _$TouchInfoFromJson(json);
  Map<String, dynamic> toJson() => _$TouchInfoToJson(this);

  static TouchInfo fromJsonModel(Object? json) => TouchInfo.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(TouchInfo e) => e.toJson();
}
