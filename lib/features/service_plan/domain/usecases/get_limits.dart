import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class GetLimitsUseCase implements UseCase<LimitsEntity, Null> {
  final ProfileRepository _profileRepository;

  const GetLimitsUseCase(this._profileRepository);

  @override
  Future<LimitsEntity> call(Null params) async {
    final either = await _profileRepository.limits();
    return either.fold(
      (failure) => throw failure,
      (limits) => limits,
    );
  }
}
