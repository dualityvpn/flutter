import 'package:collection/collection.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/data/models/routing.dart';
import 'package:json_annotation/json_annotation.dart';

part 'rule_model.g.dart';

@JsonSerializable()
class RuleModel {
  final String groupId;
  final Routing routing;
  final List<String> dns;
  final int index;
  final String? name;
  final bool isSelected;

  RuleModel({
    required this.groupId,
    required this.routing,
    this.dns = const [],
    required this.index,
    this.name,
    this.isSelected = false,
  });

  factory RuleModel.fromJson(Map<String, dynamic> json) => _$RuleModelFromJson(json);
  Map<String, dynamic> toJson() => _$RuleModelToJson(this);

  RuleModel copyWith(
    bool? isSelected,
  ) => RuleModel(
    groupId: groupId,
    routing: routing,
    index: index,
    dns: dns,
    name: name,
    isSelected: isSelected ?? this.isSelected,
  );

  @override
  bool operator ==(Object other) =>
      other is RuleModel &&
      groupId == other.groupId &&
      index == other.index &&
      name == other.name &&
      isSelected == other.isSelected &&
      routing == other.routing &&
      const ListEquality().equals(dns, other.dns);
}

extension RuleModelX on RuleModel {
  RuleEntity toEntity({
    required String countryCode,
    required bool isPremium,
  }) => RuleEntity(
    index: index,
    name: name,
    server: RemoteVpnServerEntity(
      id: groupId,
      countryCode: countryCode,
      isPremium: isPremium,
    ),
    routing: routing.toEntity(),
    dns: dns,
    isSelected: isSelected,
  );
}
