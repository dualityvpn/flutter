import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/vpn/vpn_service.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/domain/usecases/get_rules.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/domain/usecases/change_request_config.dart';
import 'package:duality/features/servers/domain/usecases/get_server.dart';
import 'package:duality/features/servers/domain/usecases/load_servers.dart';
import 'package:duality/features/servers/domain/usecases/select_request_config.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/usecases/get_config_request.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'servers_bloc.freezed.dart';
part 'servers_event.dart';
part 'servers_state.dart';

@injectable
class ServersBloc extends Bloc<ServersEvent, ServersState> {
  final LoadServersUseCase _loadServersUseCase;
  final SelectRequestConfigUseCase _saveRequestConfigUseCase;
  final ChangeRequestConfigUseCase _changeRequestConfigUseCase;
  final ServersInnerDatasource _serversInnerDatasource;
  final GetServerUseCase _getServerUseCase;
  final GetConfigRequestUseCase _getConfigRequestUseCase;
  final GetRulesUseCase _getRulesUseCase;
  final VpnService _vpnService;

  ServersBloc(
    this._loadServersUseCase,
    this._saveRequestConfigUseCase,
    this._serversInnerDatasource,
    this._getServerUseCase,
    this._getConfigRequestUseCase,
    this._getRulesUseCase,
    this._vpnService,
    this._changeRequestConfigUseCase,
  ) : super(const _Servers()) {
    on<_ServersLoadEvent>(_onLoad);
    on<_ServersSelectServerEvent>(_onSelectServer);
    on<_ServersSelectRuleEvent>(_onSelectRule);
  }

  FutureOr<void> _onLoad(
    _ServersLoadEvent event,
    Emitter<ServersState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    try {
      final (
        List<RemoteVpnServerEntity> servers,
        RemoteVpnServerEntity? server,
        List<RuleEntity> rules,
        ConfigRequestEntity? configRequestEntity,
      ) = await (
        _loadServersUseCase.call(null),
        _getServerUseCase.call(null),
        _getRulesUseCase.call(null),
        _getConfigRequestUseCase.call(VpnConnectionType.disconnected),
      ).wait;

      RemoteVpnServerEntity? selectedServer = configRequestEntity is RuleEntity ? null : server;
      RuleEntity? selectedRule = configRequestEntity is RuleEntity ? configRequestEntity : null;

      emit(
        state.copyWith(
          isLoading: false,
          servers: servers,
          selectedServer: selectedServer,
          editable: true, // Always allow server selection
          rules: rules,
          selectedRule: selectedRule,
        ),
      );
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      emit(
        state.copyWith(
          failure: failure,
          isLoading: false,
          showMessage: true,
          editable: true, // Always allow server selection
        ),
      );
    }
  }

  FutureOr<void> _onSelectServer(
    _ServersSelectServerEvent event,
    Emitter<ServersState> emit,
  ) async {
    if (state.selectedServer == event.server) {
      return;
    }
    emit(state.copyWith(isLoading: true));

    final ConfigRequestEntity? configRequestEntity = await _getConfigRequestUseCase.call(
      VpnConnectionType.disconnected,
    );
    if (configRequestEntity is RuleEntity) {
      await _changeRequestConfigUseCase.call(configRequestEntity.copyWith(isSelected: false));
    }
    final ConfigRequestEntity newConfigRequestEntity = ConfigRequestEntity.fromServer(event.server);
    final Either<Failure, void> either = await _saveRequestConfigUseCase.call(newConfigRequestEntity);
    either.fold(
      (l) => emit(
        state.copyWith(
          failure: l,
          showMessage: true,
          isLoading: false,
        ),
      ),
      (r) {
        emit(
          state.copyWith(
            isLoading: false,
            selectedServer: event.server,
            selectedRule: null,
          ),
        );
        _serversInnerDatasource.serversStream.add(ServicePlanEvent.changeRequestConfig(newConfigRequestEntity));
      },
    );
  }

  FutureOr<void> _onSelectRule(
    _ServersSelectRuleEvent event,
    Emitter<ServersState> emit,
  ) async {
    if (state.selectedRule == event.rule) {
      return;
    }
    emit(state.copyWith(isLoading: true));
    final Either<Failure, void> either = await _saveRequestConfigUseCase.call(event.rule);
    either.fold(
      (l) => emit(
        state.copyWith(
          failure: l,
          showMessage: true,
          isLoading: false,
        ),
      ),
      (r) {
        emit(
          state.copyWith(
            isLoading: false,
            selectedRule: event.rule,
            selectedServer: null,
          ),
        );
        _serversInnerDatasource.serversStream.add(ServicePlanEvent.changeRequestConfig(event.rule));
      },
    );
  }
}
