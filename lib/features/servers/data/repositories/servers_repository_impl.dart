part of 'package:duality/features/servers/domain/repositories/servers_repository.dart';

@LazySingleton(as: ServersRepository)
class ServersRepositoryImpl implements ServersRepository {
  final ServersRemoteDatasource _serversRemoteDatasource;
  final ServersLocalDatasource _serversLocalDatasource;
  final ExceptionToFailureConverter _converter;
  final RoutingRepository _routingRepository;
  final AppUser _appUser;

  ServersRepositoryImpl(
    this._serversRemoteDatasource,
    this._serversLocalDatasource,
    this._converter,
    this._routingRepository,
    this._appUser,
  );

  static const Duration cacheTime = Duration(minutes: 5);

  DateTime? lastUpdateTime;
  List<RemoteVpnServerEntity> _servers = <RemoteVpnServerEntity>[];

  @override
  Future<Either<Failure, List<RemoteVpnServerEntity>>> list() async {
    try {
      final List<RemoteVpnServer> servers = await _serversRemoteDatasource.list();
      lastUpdateTime = DateTime.now();
      _servers = servers.map((server) => server.toEntity()).toList();
      if (_appUser.configRequestEntity == null && servers.isNotEmpty) {
        final RemoteVpnServerEntity vpnServerEntity = servers.first.toEntity();
        final ConfigRequestEntity configRequestEntity = ConfigRequestEntity.fromServer(vpnServerEntity);
        _appUser.configRequestEntity = configRequestEntity;

        await saveConfigRequest(configRequestEntity);
      }
      return Right(servers.map((s) => s.toEntity()).toList());
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<void> delete() async => await _serversLocalDatasource.delete();

  @override
  Future<ConfigRequestEntity?> getConfigRequest() async {
    final (
      ConfigRequest? configRequest,
      RemoteVpnServerEntity? serverEntity,
      Either<Failure, List<RuleModel>> rulesEither,
    ) = await (
      _serversLocalDatasource.getConfigRequest(),
      getServer(),
      _routingRepository.getRules(),
    ).wait;
    final List<RuleModel> rulesModels = rulesEither.fold(
      (_) => [],
      (r) => r,
    );
    final RuleModel? ruleModel = rulesModels.firstWhereOrNull((rule) => rule.isSelected);
    ConfigRequestEntity? configRequestEntity =
        ruleModel?.toEntity(
          countryCode: serverEntity?.countryCode ?? "",
          isPremium: serverEntity?.isPremium ?? false,
        ) ??
        configRequest?.toEntity(
          countryCode: serverEntity?.countryCode ?? "",
          isPremium: serverEntity?.isPremium ?? false,
        );

    _appUser.configRequestEntity = configRequestEntity;

    return configRequestEntity;
  }

  @override
  Future<Either<Failure, void>> saveConfigRequest(ConfigRequestEntity configRequestEntity) async {
    try {
      await _serversLocalDatasource.saveConfigRequest(configRequestEntity.toModel());
      await _saveServer(configRequestEntity.server);
      _appUser.configRequestEntity = configRequestEntity;
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<RemoteVpnServerEntity?> getServer() async => (await _serversLocalDatasource.getServer())?.toEntity();

  Future<Either<Failure, void>> _saveServer(RemoteVpnServerEntity server) async {
    try {
      await _serversLocalDatasource.saveServer(server.toModel());
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<List<RemoteVpnServerEntity>> servers() async {
    final DateTime now = DateTime.now();
    if (lastUpdateTime != null && now.difference(lastUpdateTime!).inSeconds < cacheTime.inSeconds) {
      return _servers;
    } else {
      final Either<Failure, List<RemoteVpnServerEntity>> serversEither = await list();
      return serversEither.fold(
        (l) => _servers,
        (r) => r,
      );
    }
  }
}
