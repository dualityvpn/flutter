import 'dart:developer' as developer;
import 'package:logging/logging.dart' as logging;

import 'package:duality/core/services/vpn_logger/event_logger_category.dart';
import 'package:duality/core/services/vpn_logger/logger_level.dart';

class EventLogger {
  static final EventLogger defaultLogger = EventLogger(
    category: EventLoggerCategory.defaultCategory.category,
  );

  final String category;
  late final logging.Logger _logger;

  EventLogger({required this.category}) {
    _logger = logging.Logger(category);
  }

  factory EventLogger.fromCategory(EventLoggerCategory category) {
    return EventLogger(category: category.category);
  }

  void log({
    required LoggerLevel level,
    required String message,
    Map<String, String>? metadata,
    String? file,
    String? function,
    int? line,
  }) {
    final loggingLevel = _convertToLoggingLevel(level);

    var formattedMessage = message;
    if (metadata != null && metadata.isNotEmpty) {
      final metadataString = metadata.entries.map((e) => '${e.key}: ${e.value}').join(', ');
      formattedMessage = '$message [$metadataString]';
    }

    _logger.log(loggingLevel, formattedMessage);

    // Also log to developer console for debugging
    developer.log(
      formattedMessage,
      name: category,
      level: level.priority,
    );
  }

  void debug(
    String message, {
    Map<String, String>? metadata,
    String? file,
    String? function,
    int? line,
  }) {
    log(
      level: LoggerLevel.debug,
      message: message,
      metadata: metadata,
      file: file,
      function: function,
      line: line,
    );
  }

  void info(
    String message, {
    Map<String, String>? metadata,
    String? file,
    String? function,
    int? line,
  }) {
    log(
      level: LoggerLevel.info,
      message: message,
      metadata: metadata,
      file: file,
      function: function,
      line: line,
    );
  }

  void warning(
    String message, {
    Map<String, String>? metadata,
    String? file,
    String? function,
    int? line,
  }) {
    log(
      level: LoggerLevel.warning,
      message: message,
      metadata: metadata,
      file: file,
      function: function,
      line: line,
    );
  }

  void error(
    String message, {
    Map<String, String>? metadata,
    String? file,
    String? function,
    int? line,
  }) {
    log(
      level: LoggerLevel.error,
      message: message,
      metadata: metadata,
      file: file,
      function: function,
      line: line,
    );
  }

  void critical(
    String message, {
    Map<String, String>? metadata,
    String? file,
    String? function,
    int? line,
  }) {
    log(
      level: LoggerLevel.critical,
      message: message,
      metadata: metadata,
      file: file,
      function: function,
      line: line,
    );
  }

  logging.Level _convertToLoggingLevel(LoggerLevel level) {
    switch (level) {
      case LoggerLevel.trace:
        return logging.Level.FINEST;
      case LoggerLevel.debug:
        return logging.Level.FINE;
      case LoggerLevel.info:
        return logging.Level.INFO;
      case LoggerLevel.notice:
        return logging.Level.CONFIG;
      case LoggerLevel.warning:
        return logging.Level.WARNING;
      case LoggerLevel.error:
        return logging.Level.SEVERE;
      case LoggerLevel.critical:
        return logging.Level.SHOUT;
    }
  }

  static void disableRemoteLogger() {
    // Placeholder for remote logger disable functionality
    // In a real implementation, this would disable any remote logging services
  }
}
