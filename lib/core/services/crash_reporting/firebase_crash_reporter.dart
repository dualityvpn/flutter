import 'package:duality/core/services/crash_reporting/crash_reporter.dart';
import 'package:duality/core/services/firebase/firebase_service.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Firebase Crashlytics, on Android.
final class FirebaseCrashReporter implements CrashReporter {
  final FirebaseService _firebaseService;

  FirebaseCrashReporter(this._firebaseService);

  @override
  Future<void> record(Object error, StackTrace? stackTrace) async {
    await _firebaseService.firebaseApp();
    await FirebaseCrashlytics.instance.recordError(error, stackTrace);
  }
}
