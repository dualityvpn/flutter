import 'package:duality/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/firebase/firebase_service_impl.dart';

abstract interface class FirebaseService {
  Future<FirebaseApp?> firebaseApp();
}
