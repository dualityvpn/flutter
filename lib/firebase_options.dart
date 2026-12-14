import 'package:duality/core/constants/environment_constants.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// [FirebaseOptions] of the Firebase project, built from the build-time values
/// (`firebase_*` keys of the env file). The file holds no value of its own; do not
/// replace it with the output of `flutterfire configure`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('DefaultFirebaseOptions have not been configured for web.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: EnvironmentConstants.firebaseApiKey,
    appId: EnvironmentConstants.firebaseAppId,
    messagingSenderId: EnvironmentConstants.firebaseMessagingSenderId,
    projectId: EnvironmentConstants.firebaseProjectId,
    storageBucket: EnvironmentConstants.firebaseStorageBucket,
    androidClientId: EnvironmentConstants.firebaseClientId,
  );
}
