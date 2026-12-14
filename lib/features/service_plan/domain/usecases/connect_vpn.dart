import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/repositories/vpn_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ConnectVpnUseCase implements UseCase<ConfigWithOutbound, ConfigRequest> {
  final VpnRepository _vpnRepository;

  const ConnectVpnUseCase(this._vpnRepository);

  @override
  Future<ConfigWithOutbound> call(ConfigRequest params) async {
    final either = await _vpnRepository.config(params);
    return either.fold(
      (failure) => throw failure,
      (config) => config,
    );
  }
}
