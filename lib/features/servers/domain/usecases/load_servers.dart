import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/domain/repositories/servers_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class LoadServersUseCase implements UseCase<List<RemoteVpnServerEntity>, Null> {
  final ServersRepository _serversRepository;

  const LoadServersUseCase(this._serversRepository);

  @override
  Future<List<RemoteVpnServerEntity>> call(Null params) async {
    final List<RemoteVpnServerEntity> servers = await _serversRepository.servers();
    return servers;
  }
}
