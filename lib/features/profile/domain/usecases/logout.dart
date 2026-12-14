import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class LogoutUseCase implements UseCase<void, Null> {
  final ProfileRepository _profileRepository;

  const LogoutUseCase(this._profileRepository);

  @override
  Future<Either<Failure, void>> call(Null params) async => await _profileRepository.logout();
}
