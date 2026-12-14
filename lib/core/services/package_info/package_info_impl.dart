import 'package:duality/core/services/package_info/package_info.dart';
import 'package:injectable/injectable.dart';
import 'package:package_info_plus/package_info_plus.dart';

@LazySingleton(as: PackageInfoService)
class PackageInfoImpl implements PackageInfoService {
  bool initialized = false;

  PackageInfo? _packageInfo;

  @override
  Future<PackageInfo> packageInfo() async {
    if (initialized) return _packageInfo!;
    _packageInfo = await PackageInfo.fromPlatform();
    initialized = true;
    return _packageInfo!;
  }
}
