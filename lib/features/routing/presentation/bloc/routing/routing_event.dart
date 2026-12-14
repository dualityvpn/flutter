part of 'routing_bloc.dart';

@freezed
class RoutingEvent with _$RoutingEvent {
  const factory RoutingEvent.init() = _RoutingInitEvent;

  const factory RoutingEvent.deleteRule(int index) = _RoutingDeleteRuleEvent;
}
