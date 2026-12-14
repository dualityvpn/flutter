import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ResetPasswordUseCase implements UseCase<bool, String> {
  final AuthRepository _authRepository;

  const ResetPasswordUseCase(this._authRepository);

  @override
  Future<bool> call(String email) async => await _authRepository.restore(email);
}
