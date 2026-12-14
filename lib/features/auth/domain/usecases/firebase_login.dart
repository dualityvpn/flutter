import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:duality/features/auth/domain/repositories/google_repository.dart';
import 'package:duality/features/auth/domain/usecases/firebase_login_params.dart';
import 'package:injectable/injectable.dart';

@injectable
class FirebaseLoginUseCase implements UseCase<TokenModel, FirebaseLoginParams> {
  final GoogleRepository _googleRepository;
  final AuthRepository _authRepository;
  final LoggerService _loggerService;
  final ExceptionToFailureConverter _converter;

  const FirebaseLoginUseCase(
    this._googleRepository,
    this._authRepository,
    this._loggerService,
    this._converter,
  );

  @override
  Future<TokenModel> call(FirebaseLoginParams params) async {
    try {
      _loggerService.log(
        '🚀 FirebaseLoginUseCase: Starting login with scopes: ${params.scopes}',
      );

      final credential = await _googleRepository.googleSignIn(
        scopeHint: params.scopes,
      );

      final userCredential = await _googleRepository.firebaseGoogleSignIn(
        credential,
      );

      // Get Firebase ID token
      final String? firebaseIdToken = await userCredential.user?.getIdToken();
      if (firebaseIdToken == null) {
        throw const MessageFailure(
          '❌ WelcomeBloc: No Firebase ID token received',
        );
      }

      final tokenModel = await _authRepository.firebaseLogin(
        firebaseIdToken,
        referralCode: params.referralCode,
        referrerUserId: params.referrerUserId,
      );

      _loggerService.log(
        '✅ FirebaseLoginUseCase: Login successful',
      );
      return tokenModel;
    } catch (e, s) {
      _loggerService.log('❌ FirebaseLoginUseCase: Error - $e');
      throw _converter.convert(e, s);
    }
  }
}
