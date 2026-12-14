import 'package:json_annotation/json_annotation.dart';

part 'limit.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Limit {
  final int currentUsage;
  final int? maxUsage;
  final DateTime? nextReset;

  Limit({
    required this.currentUsage,
    this.maxUsage,
    this.nextReset,
  });

  factory Limit.fromJson(Map<String, dynamic> json) => _$LimitFromJson(json);
  Map<String, dynamic> toJson() => _$LimitToJson(this);

  double? get maxUsageInGb => maxUsage == null ? null : maxUsage! / 1024 / 1024 / 1024;

  double get currentUsageInGb => currentUsage / 1024 / 1024 / 1024;
}
