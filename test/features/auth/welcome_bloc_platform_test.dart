import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/firebase/firebase_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/auth/data/repositories/unsupported_google_repository.dart';
import 'package:duality/features/auth/domain/usecases/firebase_login.dart';
import 'package:duality/features/auth/presentation/bloc/welcome/welcome_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebase extends Mock implements FirebaseService {}

class _MockFirebaseLogin extends Mock implements FirebaseLoginUseCase {}

class _MockLogger extends Mock implements LoggerService {}

class _MockReferral extends Mock implements ReferralService {}

class _MockAppsFlyer extends Mock implements AppsFlyerService {}

/// The welcome screen on a platform without Google sign-in (Windows): it leaves its loading
/// state and hides the Google button instead of waiting for ever.
void main() {
  test('without Google sign-in the welcome screen finishes loading', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final firebase = _MockFirebase();
    when(() => firebase.firebaseApp()).thenAnswer((_) async => null);
    final bloc = WelcomeBloc(
      firebase,
      _MockFirebaseLogin(),
      const UnsupportedGoogleRepository(),
      AppInnerDatasource(),
      _MockLogger(),
      _MockReferral(),
      _MockAppsFlyer(),
    );

    bloc.add(const WelcomeEvent.init());

    await expectLater(
      bloc.stream,
      emitsThrough(isA<WelcomeState>()
          .having((state) => state.isLoading, 'isLoading', false)
          .having((state) => state.supportsGoogleAuthenticate, 'supportsGoogleAuthenticate', false)),
    );
    await bloc.close();
  });
}
