part of 'servers_bloc.dart';

@freezed
abstract class ServersEvent with _$ServersEvent {
  const factory ServersEvent.load() = _ServersLoadEvent;

  const factory ServersEvent.selectServer(RemoteVpnServerEntity server) = _ServersSelectServerEvent;

  const factory ServersEvent.selectRule(RuleEntity rule) = _ServersSelectRuleEvent;
}
