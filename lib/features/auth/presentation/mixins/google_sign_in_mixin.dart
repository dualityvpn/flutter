import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/features/auth/domain/repositories/google_repository.dart';

/// Mixin for Google Sign-In initialization
/// Following DRY principle - single place for Google Sign-In setup logic
///
/// Usage:
/// ```dart
/// class MyBloc extends Bloc with GoogleSignInMixin {
///   final GoogleRepository googleRepository;
///
///   Future<void> someMethod() async {
///     await initializeGoogleSignIn(googleRepository);
///     // Now Google Sign-In is ready to use
///   }
/// }
/// ```
mixin GoogleSignInMixin {
  /// Initializes Google Sign-In with platform-specific configuration
  /// Must be called before any Google authentication attempts
  Future<void> initializeGoogleSignIn(GoogleRepository googleRepository) async {
    // The OAuth client id of the Firebase project (the androidClientId of
    // DefaultFirebaseOptions.android), read where it is defined: the Firebase options have
    // no entry for platforms without Firebase, such as Windows.
    await googleRepository.initialize(
      serverClientId: EnvironmentConstants.firebaseClientId,
    );
  }
}
