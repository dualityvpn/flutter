import 'package:collection/collection.dart';
import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/domain/repositories/servers_repository.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:injectable/injectable.dart';

@injectable
class GetConfigRequestUseCase implements UseCase<ConfigRequestEntity?, VpnConnectionType> {
  final ServersRepository _serverRepository;
  final AppUser _appUser;

  const GetConfigRequestUseCase(
    this._serverRepository,
    this._appUser,
  );

  @override
  Future<ConfigRequestEntity?> call(VpnConnectionType params) async {
    if (_appUser.configRequestEntity != null && params == VpnConnectionType.connected) {
      return _appUser.configRequestEntity!;
    }
    final ConfigRequestEntity? configRequestEntity = await _serverRepository.getConfigRequest();
    if (configRequestEntity != null) {
      final List<RemoteVpnServerEntity> servers = await _serverRepository.servers();
      if (servers.isEmpty) {
        return null;
      }
      final RemoteVpnServerEntity? selectedServer = servers.firstWhereOrNull(
        (s) => s.id == configRequestEntity.server.id,
      );
      if (selectedServer == null) {
        final RemoteVpnServerEntity server = servers.first;
        return configRequestEntity.copyWith(server: server);
      }

      return configRequestEntity;
    }

    final serversEither = await _serverRepository.list();
    final List<RemoteVpnServerEntity> servers = serversEither.fold(
      (failure) => throw failure,
      (servers) => servers,
    );

    if (servers.isEmpty) {
      throw const EmptyServerListFailure();
    }
    final server = servers.first;

    return ConfigRequestEntity.fromServer(server);
  }
}
