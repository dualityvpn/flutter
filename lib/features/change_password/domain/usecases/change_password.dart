import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/profile/data/models/change_password_model.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ChangePasswordUseCase implements UseCase<void, ChangePasswordModel> {
  final ProfileRepository _profileRepository;

  const ChangePasswordUseCase(this._profileRepository);

  @override
  Future<Either<Failure, void>> call(ChangePasswordModel params) async =>
      await _profileRepository.changePassword(params);
}
