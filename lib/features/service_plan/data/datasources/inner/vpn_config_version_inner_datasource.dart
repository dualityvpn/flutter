import 'package:duality/features/service_plan/domain/entities/vpn_config_version.dart';
import 'package:injectable/injectable.dart';

/// The configuration version the app connects with. Held in memory: every launch of the app
/// starts with the enhanced configuration again.
@singleton
class VpnConfigVersionInnerDatasource {
  VpnConfigVersion version = VpnConfigVersion.v4;
}
