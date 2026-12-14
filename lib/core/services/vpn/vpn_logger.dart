import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:duality/core/services/vpn_logger/logger.dart';
import 'package:flutter/foundation.dart';

class VpnLogger {
  static final VpnLogger _instance = VpnLogger._internal();
  factory VpnLogger() => _instance;
  VpnLogger._internal();

  static const String _vpnLogFileName = 'duality_vpn.log';
  static const String _xrayLogFileName = 'xray.log';
  static const String _tun2socksLogFileName = 'tun2socks.log';

  static const int _maxLogFileSize = 1024 * 1024; // 1MB max file size
  static const int _maxLogLines = 10000;

  File? _vpnLogFile;
  File? _xrayLogFile;
  File? _tun2socksLogFile;

  bool _isInitialized = false;
  bool _loggingEnabled = true;

  /// Initialize VPN logging system - only in debug mode
  Future<void> init() async {
    if (_isInitialized) return;
    if (!kDebugMode) return; // Skip initialization in release mode

    try {
      final logsDir = await _getLogsDirectory();

      _vpnLogFile = File('${logsDir.path}/$_vpnLogFileName');
      _xrayLogFile = File('${logsDir.path}/$_xrayLogFileName');
      _tun2socksLogFile = File('${logsDir.path}/$_tun2socksLogFileName');

      // Create log files if they don't exist
      await _vpnLogFile!.create(recursive: true);
      await _xrayLogFile!.create(recursive: true);
      await _tun2socksLogFile!.create(recursive: true);

      _isInitialized = true;

      EventLogger.defaultLogger.info('VPN Logger initialized');
      logVpn('VPN Logger initialized - files ready');
    } catch (e) {
      EventLogger.defaultLogger.error('Failed to initialize VPN Logger: $e');
    }
  }

  /// Get logs directory for VPN logs
  Future<Directory> _getLogsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final logsDir = Directory('${appDir.path}/vpn_logs');

    if (!await logsDir.exists()) {
      await logsDir.create(recursive: true);
    }

    return logsDir;
  }

  /// Log VPN-related events (connection, disconnection, errors) - debug only
  void logVpn(String message, {String level = 'INFO'}) {
    if (!kDebugMode || !_isInitialized || !_loggingEnabled) return;

    _writeLogEntry(_vpnLogFile!, message, level, 'VPN');
  }

  /// Log Xray-specific messages (from native Xray library) - debug only
  void logXray(String message, {String level = 'INFO'}) {
    if (!kDebugMode || !_isInitialized || !_loggingEnabled) return;

    _writeLogEntry(_xrayLogFile!, message, level, 'XRAY');
  }

  /// Log Tun2Socks-specific messages - debug only
  void logTun2Socks(String message, {String level = 'INFO'}) {
    if (!kDebugMode || !_isInitialized || !_loggingEnabled) return;

    _writeLogEntry(_tun2socksLogFile!, message, level, 'TUN2SOCKS');
  }

  /// Write log entry to file with rotation
  void _writeLogEntry(File logFile, String message, String level, String component) {
    try {
      final timestamp = DateTime.now().toUtc().toIso8601String();
      final pid = Platform.isAndroid ? 'PID-${Platform.version}' : 'PID-Unknown';
      final logEntry = '$timestamp $level [$component] $pid: $message\n';

      // Check if file needs rotation
      if (logFile.lengthSync() > _maxLogFileSize) {
        _rotateLogFile(logFile);
      }

      logFile.writeAsStringSync(logEntry, mode: FileMode.append, flush: true);
    } catch (e) {
      EventLogger.defaultLogger.error('Failed to write VPN log: $e');
    }
  }

  /// Rotate log file when it gets too large
  void _rotateLogFile(File logFile) {
    try {
      final rotateFile = File('${logFile.path}.rotate');

      // Move current file to rotate file
      if (logFile.existsSync()) {
        logFile.copySync(rotateFile.path);
        logFile.writeAsStringSync(''); // Clear current file
      }
    } catch (e) {
      EventLogger.defaultLogger.error('Failed to rotate log file: $e');
    }
  }

  /// Get all VPN logs as a single string for debug menu - debug only
  Future<String> getAllVpnLogs() async {
    if (!kDebugMode) return 'Logging disabled in release mode';
    if (!_isInitialized) {
      await init();
    }

    final logs = StringBuffer();

    // Device info header
    logs.writeln('=== DUALITY VPN LOGS ===');
    logs.writeln('Platform: ${Platform.operatingSystem}');
    logs.writeln('Version: ${Platform.version}');
    logs.writeln('Generated: ${DateTime.now().toIso8601String()}');
    logs.writeln('');

    try {
      // Add VPN logs
      if (_vpnLogFile != null && await _vpnLogFile!.exists()) {
        logs.writeln('=== VPN LOGS ===');

        // Check for rotated logs first
        final rotateFile = File('${_vpnLogFile!.path}.rotate');
        if (await rotateFile.exists()) {
          logs.writeln(await rotateFile.readAsString());
        }

        logs.writeln(await _vpnLogFile!.readAsString());
        logs.writeln('');
      }

      // Add Xray logs
      if (_xrayLogFile != null && await _xrayLogFile!.exists()) {
        logs.writeln('=== XRAY LOGS ===');

        final rotateFile = File('${_xrayLogFile!.path}.rotate');
        if (await rotateFile.exists()) {
          logs.writeln(await rotateFile.readAsString());
        }

        logs.writeln(await _xrayLogFile!.readAsString());
        logs.writeln('');
      }

      // Add Tun2Socks logs
      if (_tun2socksLogFile != null && await _tun2socksLogFile!.exists()) {
        logs.writeln('=== TUN2SOCKS LOGS ===');

        final rotateFile = File('${_tun2socksLogFile!.path}.rotate');
        if (await rotateFile.exists()) {
          logs.writeln(await rotateFile.readAsString());
        }

        logs.writeln(await _tun2socksLogFile!.readAsString());
        logs.writeln('');
      }
    } catch (e) {
      logs.writeln('Error reading logs: $e');
    }

    return logs.toString();
  }

  /// Clear all VPN logs - debug only
  Future<void> clearAllLogs() async {
    if (!kDebugMode || !_isInitialized) return;

    try {
      // Clear main log files
      if (_vpnLogFile != null && await _vpnLogFile!.exists()) {
        await _vpnLogFile!.writeAsString('');
      }
      if (_xrayLogFile != null && await _xrayLogFile!.exists()) {
        await _xrayLogFile!.writeAsString('');
      }
      if (_tun2socksLogFile != null && await _tun2socksLogFile!.exists()) {
        await _tun2socksLogFile!.writeAsString('');
      }

      // Clear rotated log files
      final logsDir = await _getLogsDirectory();
      final files = await logsDir.list().toList();

      for (final file in files) {
        if (file.path.endsWith('.rotate')) {
          await file.delete();
        }
      }

      logVpn('All VPN logs cleared');
    } catch (e) {
      EventLogger.defaultLogger.error('Failed to clear VPN logs: $e');
    }
  }

  /// Enable/disable VPN logging
  void setLoggingEnabled(bool enabled) {
    _loggingEnabled = enabled;
    logVpn('VPN logging ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Get VPN logs directory path for sharing/export
  Future<String> getLogsDirectoryPath() async {
    final logsDir = await _getLogsDirectory();
    return logsDir.path;
  }

  /// Export logs to a single file for sharing - debug only
  Future<File> exportLogsToFile() async {
    if (!kDebugMode) {
      throw Exception('Log export not available in release mode');
    }
    final logsDir = await _getLogsDirectory();
    final exportFile = File('${logsDir.path}/duality_vpn_export_${DateTime.now().millisecondsSinceEpoch}.txt');

    final allLogs = await getAllVpnLogs();
    await exportFile.writeAsString(allLogs);

    return exportFile;
  }
}
