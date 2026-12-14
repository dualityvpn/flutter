part of 'package:duality/features/auth/domain/repositories/google_repository.dart';

/// Google sign-in through the google_sign_in plugin and Firebase Auth (Android).
/// `GoogleRepositoryModule` provides it.
class GoogleRepositoryImpl implements GoogleRepository {
  final GoogleSignIn _googleSignIn;
  final ExceptionToFailureConverter _converter;
  final LoggerService _loggerService;

  GoogleRepositoryImpl(
    this._googleSignIn,
    this._loggerService,
    this._converter,
  );

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    try {
      _loggerService.log(
        '🔥 GoogleRepository: Initializing with clientId: $clientId, serverClientId: $serverClientId',
      );
      await _googleSignIn.initialize(
        clientId: clientId,
        serverClientId: serverClientId,
        nonce: nonce,
        hostedDomain: hostedDomain,
      );
      _loggerService.log('✅ GoogleRepository: Initialization successful');
    } catch (e, s) {
      _loggerService.handle(
        e,
        stackTrace: s,
        msg: '❌ GoogleRepository: Initialization failed - $e',
      );
      throw _converter.convert(e, s);
    }
  }

  @override
  bool supportsAuthenticate() {
    try {
      final supports = _googleSignIn.supportsAuthenticate();
      _loggerService.log(
        '🔍 GoogleRepository: supportsAuthenticate = $supports',
      );
      return supports;
    } catch (e, s) {
      _loggerService.handle(
        e,
        stackTrace: s,
        msg: "GoogleRepository: supportsAuthenticate failed",
      );
      return false;
    }
  }

  @override
  Future<GoogleSignInAccount> googleSignIn({
    List<String> scopeHint = const <String>[],
  }) async {
    try {
      _loggerService.log(
        '🚀 GoogleRepository: Starting authentication with scopes: $scopeHint',
      );
      final googleSignInAccount = await _googleSignIn.authenticate(
        scopeHint: scopeHint,
      );
      _loggerService.log('✅ GoogleRepository: Authentication successful');
      _loggerService.log(
        '👤 User: ${googleSignInAccount.email} (${googleSignInAccount.displayName})',
      );
      return googleSignInAccount;
    } catch (e, s) {
      _loggerService.handle(
        e,
        stackTrace: s,
        msg: '❌ GoogleRepository: Authentication failed',
      );
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<UserCredential> firebaseGoogleSignIn(
    GoogleSignInAccount googleCredential,
  ) async {
    try {
      final credential = GoogleAuthProvider.credential(
        idToken: googleCredential.authentication.idToken,
      );
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);
      _loggerService.log(
        '✅ GoogleRepository: Firebase login credentials obtained',
      );
      return userCredential;
    } catch (e, s) {
      _loggerService.handle(
        e,
        stackTrace: s,
        msg: '❌ GoogleRepository: Firebase login failed - $e',
      );
      throw _converter.convert(e, s);
    }
  }
}
