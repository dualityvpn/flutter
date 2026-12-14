import 'package:duality/core/enums/routing_mode.dart';
import 'package:duality/features/service_plan/domain/entities/routing_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'routing.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Routing {
  final RoutingMode mode;
  final Map<String, String> geo;

  const Routing({
    required this.mode,
    this.geo = const {},
  });

  factory Routing.fromJson(Map<String, dynamic> json) => _$RoutingFromJson(json);
  Map<String, dynamic> toJson() => _$RoutingToJson(this);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Routing && runtimeType == other.runtimeType && mode == other.mode && mapEquals(geo, other.geo);
}

extension RoutingX on Routing {
  RoutingEntity toEntity() => RoutingEntity(
    mode: mode,
    geo: geo,
  );
}
