import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:duality/features/servers/domain/repositories/servers_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class DeleteRuleUseCase implements UseCase<bool, int> {
  final RoutingRepository _routingRepository;
  final ServersRepository _serversRepository;

  const DeleteRuleUseCase(
    this._routingRepository,
    this._serversRepository,
  );

  @override
  Future<bool> call(int index) async {
    final deletedEither = await _routingRepository.deleteRule(index);
    return deletedEither.fold(
      (failure) => throw failure,
      (deleted) async {
        if (deleted) {
          await _serversRepository.delete();
          return true;
        }
        return false;
      },
    );
  }
}
