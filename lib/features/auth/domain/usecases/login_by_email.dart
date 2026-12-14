import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/auth/domain/entities/login_entity.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class LoginByEmailUseCase implements UseCase<TokenModel, LoginEntity> {
  final AuthRepository _authRepository;

  const LoginByEmailUseCase(this._authRepository);

  @override
  Future<TokenModel> call(LoginEntity params) async => await _authRepository.login(params);
}
