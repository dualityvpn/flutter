import 'package:json_annotation/json_annotation.dart';

@JsonEnum()
enum DeviceType {
  @JsonValue('apple')
  apple,
  @JsonValue('google')
  google,
}
