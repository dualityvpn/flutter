import 'package:collection/collection.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/core/utils/async_helpers.dart';
import 'package:duality/features/routing/data/models/rule_model.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/domain/repositories/servers_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class GetRulesUseCase implements UseCase<List<RuleEntity>, Null> {
  final RoutingRepository _routingRepository;
  final ServersRepository _serversRepository;

  const GetRulesUseCase(
    this._routingRepository,
    this._serversRepository,
  );

  @override
  Future<List<RuleEntity>> call(Null params) async {
    final (
      AsyncResult<List<RuleModel>> rulesResult,
      List<RemoteVpnServerEntity> servers,
    ) = await (
      attempt(() async {
        final either = await _routingRepository.getRules();
        return either.fold(
          (failure) => throw failure,
          (rules) => rules,
        );
      }),
      _serversRepository.servers(),
    ).wait;
    final List<RuleModel> rules = rulesResult.isSuccess ? rulesResult.value : [];
    final List<RuleEntity> ruleEntities = rules
        .map((rule) {
          final RemoteVpnServerEntity? server = servers.firstWhereOrNull((server) => server.id == rule.groupId);
          if (server == null) {
            return null;
          } else {
            return rule.toEntity(
              countryCode: server.countryCode,
              isPremium: server.isPremium,
            );
          }
        })
        .whereType<RuleEntity>()
        .toList();
    return ruleEntities;
  }
}
