import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

part 'package:duality/features/auth/data/repositories/google_repository_impl.dart';

abstract interface class GoogleRepository {
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  });

  bool supportsAuthenticate();

  Future<GoogleSignInAccount> googleSignIn({
    List<String> scopeHint,
  });

  Future<UserCredential> firebaseGoogleSignIn(
    GoogleSignInAccount googleCredential,
  );
}
