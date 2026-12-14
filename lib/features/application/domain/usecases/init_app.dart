import 'dart:ui';

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/firebase/firebase_service.dart';
import 'package:duality/core/usecases/usecases.dart';
import 'package:duality/features/application/domain/repositories/locale_repository.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class InitAppUseCase implements UseCase<(AppRoutes, Locale), Null> {
  final AuthRepository _authRepository;
  final FirebaseService _firebaseService;
  final LocaleRepository _localeRepository;

  const InitAppUseCase(
    this._authRepository,
    this._firebaseService,
    this._localeRepository,
  );

  @override
  Future<(AppRoutes, Locale)> call(Null params) async {
    await _firebaseService.firebaseApp();

    // Get saved locale or system locale
    final Locale? savedLocale = await _localeRepository.getSavedLocale();
    final Locale locale = savedLocale ?? _localeRepository.getSystemLocale();

    try {
      await _authRepository.getTokenModel();
      // Token exists and is valid
      return (AppRoutes.main, locale);
    } catch (_) {
      // No token or token invalid, check if user was authorized before
      try {
        final bool wasAuthorized = await _authRepository.checkUserWasAuthorized();
        return (wasAuthorized ? AppRoutes.loginByEmail : AppRoutes.welcome, locale);
      } catch (_) {
        return (AppRoutes.welcome, locale);
      }
    }
  }
}
