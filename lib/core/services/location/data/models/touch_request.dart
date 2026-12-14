import 'package:json_annotation/json_annotation.dart';

part 'touch_request.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class TouchRequest {
  final String platform;
  final String? configId;

  TouchRequest({
    required this.platform,
    this.configId,
  });

  Map<String, dynamic> toJson() => _$TouchRequestToJson(this);
}
