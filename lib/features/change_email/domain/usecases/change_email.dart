import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ChangeEmailUseCase implements UseCase<void, String> {
  final ProfileRepository _profileRepository;

  const ChangeEmailUseCase(this._profileRepository);

  @override
  Future<Either<Failure, void>> call(String email) async => await _profileRepository.changeEmail(email);
}
