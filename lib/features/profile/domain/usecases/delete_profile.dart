import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class DeleteProfileUseCase implements UseCase<void, Null> {
  final ProfileRepository _profileRepository;

  const DeleteProfileUseCase(
    this._profileRepository,
  );

  @override
  Future<Either<Failure, void>> call(Null params) async {
    final Either<Failure, void> either = await _profileRepository.delete();
    if (either.isLeft()) {
      return either;
    }
    return await _profileRepository.logout();
  }
}
