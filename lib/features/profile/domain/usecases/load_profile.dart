import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class LoadProfileUseCase implements UseCase<ProfileEntity, Null> {
  final ProfileRepository _profileRepository;

  const LoadProfileUseCase(this._profileRepository);

  @override
  Future<ProfileEntity> call(Null params) async {
    final either = await _profileRepository.load();
    return either.fold(
      (failure) => throw failure,
      (profile) => profile,
    );
  }
}
