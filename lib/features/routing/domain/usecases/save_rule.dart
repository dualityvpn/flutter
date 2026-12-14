import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class SaveRuleUseCase implements UseCase<void, RuleEntity> {
  final RoutingRepository _routingRepository;

  const SaveRuleUseCase(this._routingRepository);

  @override
  Future<Either<Failure, void>> call(RuleEntity rule) async => await _routingRepository.saveRule(rule);
}
