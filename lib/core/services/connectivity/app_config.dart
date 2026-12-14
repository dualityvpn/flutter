import 'package:duality/core/constants/environment_constants.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'app_config.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class AppConfig extends Equatable {
  final String touchEndpoint;
  final List<String> apiEndpoints;
  final String connectionConfigUrl;
  final String endpointStoreKey;

  static const String _productionEnvironment = 'prod';
  static const String _apiEndpointsSeparator = ',';

  const AppConfig({
    required this.touchEndpoint,
    required this.apiEndpoints,
    required this.connectionConfigUrl,
    required this.endpointStoreKey,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) =>
      _$AppConfigFromJson(json);

  Map<String, dynamic> toJson() => _$AppConfigToJson(this);

  /// The configuration compiled into the build. Every address comes from the
  /// build-time values (`--dart-define-from-file`, keys in `deps/env/example.json`);
  /// the code holds no host.
  factory AppConfig.defaultForEnvironment() => AppConfig.fromBuildValues(
        environment: EnvironmentConstants.environment,
        touchEndpoint: EnvironmentConstants.apiTouchEndpoint,
        apiEndpoints: EnvironmentConstants.apiEndpoints,
        connectionConfigUrl: EnvironmentConstants.connectivityConfigUrl,
      );

  /// [apiEndpoints] is the `api_endpoints` value: base URLs separated by commas,
  /// in the order they are tried. A build without the value has an empty list.
  factory AppConfig.fromBuildValues({
    required String environment,
    required String touchEndpoint,
    required String apiEndpoints,
    required String connectionConfigUrl,
  }) =>
      AppConfig(
        touchEndpoint: touchEndpoint,
        apiEndpoints: apiEndpoints
            .split(_apiEndpointsSeparator)
            .map((endpoint) => endpoint.trim())
            .where((endpoint) => endpoint.isNotEmpty)
            .toList(),
        connectionConfigUrl: connectionConfigUrl,
        endpointStoreKey: environment == _productionEnvironment
            ? 'remote_endpoint_url_prod_v2'
            : 'remote_endpoint_url_dev_v2',
      );

  @override
  List<Object?> get props => [
        touchEndpoint,
        apiEndpoints,
        connectionConfigUrl,
        endpointStoreKey,
      ];
}
