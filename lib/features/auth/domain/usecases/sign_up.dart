import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/auth/domain/entities/sign_up_entity.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class SignUpUseCase implements UseCase<TokenModel, SignUpEntity> {
  final AuthRepository _authRepository;

  const SignUpUseCase(this._authRepository);

  @override
  Future<TokenModel> call(SignUpEntity params) async => await _authRepository.signUp(params);
}
