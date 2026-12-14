part of 'routing_bloc.dart';

@freezed
sealed class RoutingState with _$RoutingState {
  const factory RoutingState.initial({
    @Default(false) bool isLoading,
    @Default(false) bool showMessage,
    @Default([]) List<RuleEntity> rules,
    final Failure? failure,
  }) = _Initial;
}
