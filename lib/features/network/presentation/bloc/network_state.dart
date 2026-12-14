part of 'network_bloc.dart';

@freezed
sealed class NetworkState with _$NetworkState {
  const factory NetworkState.initial({
    @Default(false) bool isLoading,
    @Default(false) bool excludeVpnTraffic,
    @Default(true) bool internetStatusBar,
    @Default(true) bool settingsEnabled,
    final String? countryCode,
    final Failure? failure,
    @Default(false) bool showMessage,
  }) = _Initial;
}
