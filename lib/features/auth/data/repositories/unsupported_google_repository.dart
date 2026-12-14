import 'package:duality/features/auth/domain/repositories/google_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google sign-in where the platform has none: the google_sign_in plugin has no Windows
/// implementation. The sign-in screens ask [supportsAuthenticate] and hide the Google button.
final class UnsupportedGoogleRepository implements GoogleRepository {
  const UnsupportedGoogleRepository();

  @override
  Future<void> initialize({String? clientId, String? serverClientId, String? nonce, String? hostedDomain}) async {}

  @override
  bool supportsAuthenticate() => false;

  @override
  Future<GoogleSignInAccount> googleSignIn({List<String> scopeHint = const <String>[]}) =>
      throw UnsupportedError('Google sign-in is not available on this platform');

  @override
  Future<UserCredential> firebaseGoogleSignIn(GoogleSignInAccount googleCredential) =>
      throw UnsupportedError('Google sign-in is not available on this platform');
}
