import 'dart:io';

import 'package:duality/core/services/logger/app_log_sink.dart';
import 'package:injectable/injectable.dart';

/// The one place that picks where the logger also writes: `%LOCALAPPDATA%\Duality VPN\logs\app.log`
/// on Windows, nowhere else.
@module
abstract class AppLogSinkModule {
  @singleton
  AppLogSink get appLogSink {
    final localAppData = Platform.environment['LOCALAPPDATA'];
    if (!Platform.isWindows || localAppData == null) return const NoAppLogSink();
    return FileAppLogSink('$localAppData\\Duality VPN\\logs\\app.log');
  }
}
