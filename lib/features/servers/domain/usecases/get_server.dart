import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/domain/repositories/servers_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class GetServerUseCase implements UseCase<RemoteVpnServerEntity?, Null> {
  final ServersRepository _serversRepository;

  const GetServerUseCase(this._serversRepository);

  @override
  Future<RemoteVpnServerEntity?> call(Null params) async {
    final RemoteVpnServerEntity? server = await _serversRepository.getServer();
    return server;
  }
}
