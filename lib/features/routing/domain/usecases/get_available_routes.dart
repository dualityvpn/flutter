import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/routing/data/models/available_routes_response.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class GetAvailableRoutesUseCase implements UseCase<AvailableRoutesResponse, Null> {
  final RoutingRepository _routingRepository;

  const GetAvailableRoutesUseCase(this._routingRepository);

  @override
  Future<AvailableRoutesResponse> call(Null params) async {
    final either = await _routingRepository.availableRoutes();
    return either.fold(
      (failure) => throw failure,
      (response) => response,
    );
  }
}
