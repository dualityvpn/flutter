import 'package:duality/features/auth/data/models/device_type.dart';

abstract interface class DeviceInfo {
  Future<String> getDeviceId();

  DeviceType getDeviceType();
}
