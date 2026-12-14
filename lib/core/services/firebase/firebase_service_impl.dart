part of 'package:duality/core/services/firebase/firebase_service.dart';

@LazySingleton(as: FirebaseService)
class FirebaseServiceImpl implements FirebaseService {
  late final FirebaseApp? _firebaseApp;

  bool _initialize = false;

  @override
  Future<FirebaseApp?> firebaseApp() async {
    if (_initialize) {
      return _firebaseApp;
    }
    try {
      _firebaseApp = await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      _firebaseApp = null;
    }
    _initialize = true;

    return _firebaseApp;
  }
}
