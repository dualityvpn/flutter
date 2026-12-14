import 'package:duality/features/auth/data/models/device_type.dart';
import 'package:json_annotation/json_annotation.dart';

part 'device.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Device {
  final DeviceType platform;
  final String deviceId;

  Device({
    required this.platform,
    required this.deviceId,
  });

  factory Device.fromJson(Map<String, dynamic> json) => _$DeviceFromJson(json);
  Map<String, dynamic> toJson() => _$DeviceToJson(this);
}
