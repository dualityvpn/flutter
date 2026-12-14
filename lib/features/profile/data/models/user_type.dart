import 'package:freezed_annotation/freezed_annotation.dart';

enum UserType {
  @JsonValue('customer')
  customer,
  @JsonValue('developer')
  developer,
  @JsonValue('system')
  system,
  unknown,
}
