import 'package:freezed_annotation/freezed_annotation.dart';

@JsonEnum()
enum RoutingMode {
  @JsonValue('inclusive')
  inclusive,
  @JsonValue('exclusive')
  exclusive;

  bool get isExclusive => this == RoutingMode.exclusive;
}
