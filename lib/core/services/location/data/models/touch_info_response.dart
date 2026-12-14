import 'package:duality/core/services/location/data/models/touch_info.dart';
import 'package:json_annotation/json_annotation.dart';

part 'touch_info_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class TouchInfoResponse {
  final TouchInfo? locationInfo;

  TouchInfoResponse({
    this.locationInfo,
  });

  factory TouchInfoResponse.fromJson(Map<String, dynamic> json) => _$TouchInfoResponseFromJson(json);
  Map<String, dynamic> toJson() => _$TouchInfoResponseToJson(this);

  static TouchInfoResponse fromJsonModel(Object? json) =>
      TouchInfoResponse.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(TouchInfoResponse e) => e.toJson();
}
