import 'dart:io';

import 'package:duality/core/services/crash_reporting/crash_reporter.dart';
import 'package:duality/core/services/crash_reporting/firebase_crash_reporter.dart';
import 'package:duality/core/services/crash_reporting/no_crash_reporter.dart';
import 'package:duality/core/services/firebase/firebase_service.dart';
import 'package:injectable/injectable.dart';

/// The one place that picks the crash reporting of the platform the app runs on.
@module
abstract class CrashReporterModule {
  @lazySingleton
  CrashReporter crashReporter(FirebaseService firebaseService) =>
      Platform.isWindows ? const NoCrashReporter() : FirebaseCrashReporter(firebaseService);
}
