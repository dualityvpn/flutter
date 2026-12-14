import 'dart:async';

import 'package:duality/core/services/vpn/vpn_logger.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

/// Interface for VPN validation service - follows Interface Segregation Principle
abstract class VPNValidationService {
  Future<VPNValidationResult> validateConnection(ConfigWithOutbound config);
  Future<VPNValidationResult> validateConfiguration(ConfigWithOutbound config);
}

/// Implementation of VPN validation service - Single Responsibility Principle
class VPNValidationServiceImpl implements VPNValidationService {
  final VpnLogger _logger;
  final Duration _timeout;

  VPNValidationServiceImpl({
    VpnLogger? logger,
    Duration? timeout,
  }) : _logger = logger ?? VpnLogger(),
       _timeout = timeout ?? const Duration(seconds: 5);

  @override
  Future<VPNValidationResult> validateConfiguration(ConfigWithOutbound config) async {
    try {
      _logger.logVpn('Starting VPN configuration validation');

      if (config.outboundSettings.isEmpty) {
        return VPNValidationResult.failure('Configuration is empty');
      }

      final protocol = config.outboundSettings['protocol'] as String?;
      if (protocol == null || !_isValidProtocol(protocol)) {
        return VPNValidationResult.failure('Invalid or missing protocol');
      }

      _logger.logVpn('VPN configuration validation completed successfully');
      return VPNValidationResult.success('Configuration is valid');
    } catch (e) {
      _logger.logVpn('VPN configuration validation failed: $e', level: 'ERROR');
      return VPNValidationResult.failure('Configuration validation failed: $e');
    }
  }

  @override
  Future<VPNValidationResult> validateConnection(ConfigWithOutbound config) async {
    try {
      _logger.logVpn('Starting VPN connection validation');

      // Simplified validation - just check configuration validity
      // Service-level validation removed with old architecture
      final configValid = await validateConfiguration(config);
      if (!configValid.isValid) {
        return configValid;
      }

      _logger.logVpn('VPN connection validation successful');
      return VPNValidationResult.success('Connection validation passed');
    } catch (e) {
      _logger.logVpn('VPN connection validation failed: $e', level: 'ERROR');
      return VPNValidationResult.failure('Connection validation failed: $e');
    }
  }

  bool _isValidProtocol(String protocol) {
    const supportedProtocols = ['vmess', 'vless', 'trojan', 'shadowsocks', 'socks'];
    return supportedProtocols.contains(protocol.toLowerCase());
  }
}

/// Result of VPN validation operations
class VPNValidationResult {
  final bool isValid;
  final String message;
  final VPNValidationSeverity severity;

  const VPNValidationResult._({
    required this.isValid,
    required this.message,
    required this.severity,
  });

  factory VPNValidationResult.success(String message) {
    return VPNValidationResult._(
      isValid: true,
      message: message,
      severity: VPNValidationSeverity.success,
    );
  }

  factory VPNValidationResult.failure(String message) {
    return VPNValidationResult._(
      isValid: false,
      message: message,
      severity: VPNValidationSeverity.error,
    );
  }

  factory VPNValidationResult.warning(String message) {
    return VPNValidationResult._(
      isValid: true,
      message: message,
      severity: VPNValidationSeverity.warning,
    );
  }
}

enum VPNValidationSeverity {
  success,
  warning,
  error,
}
