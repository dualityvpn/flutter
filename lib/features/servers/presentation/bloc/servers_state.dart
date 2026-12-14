part of 'servers_bloc.dart';

@freezed
sealed class ServersState with _$ServersState {
  const factory ServersState.servers({
    @Default(false) bool isLoading,
    @Default(false) bool showMessage,
    @Default([]) List<RemoteVpnServerEntity> servers,
    @Default([]) List<RuleEntity> rules,
    @Default(true) bool editable,
    final RemoteVpnServerEntity? selectedServer,
    final RuleEntity? selectedRule,
    final Failure? failure,
  }) = _Servers;
}
