import 'package:json_annotation/json_annotation.dart';

part 'available_routes_response.g.dart';

@JsonSerializable()
class AvailableRoutesResponse {
  final Map<String, List<String>> routes;

  AvailableRoutesResponse({
    required this.routes,
  });

  factory AvailableRoutesResponse.fromJson(Map<String, dynamic> json) => _$AvailableRoutesResponseFromJson(json);
  Map<String, dynamic> toJson() => _$AvailableRoutesResponseToJson(this);

  static AvailableRoutesResponse fromJsonModel(Object? json) =>
      AvailableRoutesResponse.fromJson(json as Map<String, dynamic>);
  static Map<String, dynamic> toJsonModel(AvailableRoutesResponse e) => e.toJson();
}
