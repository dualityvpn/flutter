import 'dart:async';

import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/routing/data/datasources/inner/routing_inner_datasource.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/domain/usecases/delete_rule.dart';
import 'package:duality/features/routing/domain/usecases/get_rules.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/usecases/get_config_request.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'routing_bloc.freezed.dart';
part 'routing_event.dart';
part 'routing_state.dart';

@injectable
class RoutingBloc extends Bloc<RoutingEvent, RoutingState> {
  final GetRulesUseCase _getRulesUseCase;
  final DeleteRuleUseCase _deleteRuleUseCase;
  final RoutingInnerDatasource _routingInnerDatasource;
  final GetConfigRequestUseCase _getConfigRequestUseCase;
  final ServersInnerDatasource _serversInnerDatasource;

  late final StreamSubscription routingSubscription;

  RoutingBloc(
    this._getRulesUseCase,
    this._deleteRuleUseCase,
    this._routingInnerDatasource,
    this._getConfigRequestUseCase,
    this._serversInnerDatasource,
  ) : super(const _Initial()) {
    on<_RoutingInitEvent>(_onInit);
    on<_RoutingDeleteRuleEvent>(_onDeleteRule);
    routingSubscription = _routingInnerDatasource.onStream.listen((event) {
      if (!isClosed) {
        add(event);
      }
    });
  }

  FutureOr<void> _onInit(
    _RoutingInitEvent event,
    Emitter<RoutingState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    try {
      final List<RuleEntity> rules = await _getRulesUseCase.call(null);
      emit(
        state.copyWith(
          isLoading: false,
          rules: rules,
        ),
      );
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      emit(
        state.copyWith(
          isLoading: false,
          failure: failure,
          showMessage: true,
        ),
      );
    }
  }

  FutureOr<void> _onDeleteRule(
    _RoutingDeleteRuleEvent event,
    Emitter<RoutingState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final List<RuleEntity> rules = state.rules;

    try {
      final bool deleted = await _deleteRuleUseCase.call(event.index);
      if (deleted) {
        final ConfigRequestEntity? configRequestEntity = await _getConfigRequestUseCase.call(
          VpnConnectionType.disconnected,
        );
        if (configRequestEntity != null) {
          _serversInnerDatasource.serversStream.add(ServicePlanEvent.changeRequestConfig(configRequestEntity));
        }
      }

      final List<RuleEntity> newRulesList = rules.where((rule) => rule.index != event.index).toList();
      emit(
        state.copyWith(
          isLoading: false,
          rules: newRulesList,
        ),
      );
    } catch (e) {
      // On error, just set loading false
      emit(state.copyWith(isLoading: false));
    }
  }

  @override
  Future<void> close() async {
    await routingSubscription.cancel();
    return super.close();
  }
}
