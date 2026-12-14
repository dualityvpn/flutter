import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:duality/features/servers/domain/repositories/servers_repository.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:injectable/injectable.dart';

@injectable
class ChangeRequestConfigUseCase implements UseCase<void, ConfigRequestEntity> {
  final ServersRepository _serversRepository;
  final RoutingRepository _routingRepository;

  const ChangeRequestConfigUseCase(
    this._serversRepository,
    this._routingRepository,
  );

  @override
  Future<Either<Failure, void>> call(ConfigRequestEntity params) async {
    if (params is RuleEntity) {
      await _routingRepository.changeRule(params);
    }

    return await _serversRepository.saveConfigRequest(params);
  }
}
