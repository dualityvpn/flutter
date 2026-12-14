import 'dart:async';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:dartz/dartz.dart';
import 'package:duality/core/enums/routing_mode.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/utils/min_missing_list_value.dart';
import 'package:duality/features/routing/data/datasources/inner/routing_inner_datasource.dart';
import 'package:duality/features/routing/data/models/available_routes_response.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/domain/usecases/get_available_routes.dart';
import 'package:duality/features/routing/domain/usecases/get_rules.dart';
import 'package:duality/features/routing/domain/usecases/save_rule.dart';
import 'package:duality/features/routing/presentation/bloc/routing/routing_bloc.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/servers/domain/usecases/change_request_config.dart';
import 'package:duality/features/servers/domain/usecases/load_servers.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/entities/exclude_vpn_traffic_entity.dart';
import 'package:duality/features/service_plan/domain/entities/routing_entity.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'create_rule_bloc.freezed.dart';
part 'create_rule_event.dart';
part 'create_rule_state.dart';

@injectable
class CreateRuleBloc extends Bloc<CreateRuleEvent, CreateRuleState> {
  final GetAvailableRoutesUseCase _getAvailableRoutesUseCase;
  final LoadServersUseCase _loadServersUseCase;
  final SaveRuleUseCase _saveRuleUseCase;
  final GetRulesUseCase _getRulesUseCase;
  final RoutingInnerDatasource _routingInnerDatasource;
  final ChangeRequestConfigUseCase _changeRequestConfigUseCase;
  final ServersInnerDatasource _serversInnerDatasource;
  final AppUser _appUser;

  CreateRuleBloc(
    this._getAvailableRoutesUseCase,
    this._loadServersUseCase,
    this._saveRuleUseCase,
    this._getRulesUseCase,
    this._routingInnerDatasource,
    this._changeRequestConfigUseCase,
    this._serversInnerDatasource,
    this._appUser,
  ) : super(const _Initial()) {
    on<_CreateRuleHideInfoCardEvent>(_onHideInfoCard);
    on<_CreateRuleInitEvent>(_onInit);
    on<_CreateRuleSelectServerEvent>(_onSelectServer);
    on<_CreateRuleExcludeAllEvent>(_onExcludeAll);
    on<_CreateRuleSelectBypassEvent>(_onSelectBypass);
    on<_CreateRuleAddBypassFieldEvent>(_onAddBypassField);
    on<_CreateRuleSaveRuleEvent>(_onSaveRule);
    on<_CreateRuleSelectDirectionFromEvent>(_onSelectDirectionFrom);
    on<_CreateRuleSelectDirectionToEvent>(_onSelectDirectionTo);
    on<_CreateRuleAddDirectionsFieldsEvent>(_onAddDirectionsFields);
    on<_CreateRuleEditRuleEvent>(_onEditRule);
    on<_CreateRuleDeleteBypassEvent>(_onDeleteBypass);
    on<_CreateRuleDeleteDirectionEvent>(_onDeleteDirection);
    on<_CreateRuleChangeNameEvent>(_onChangeName);
    on<_CreateRuleChangeSelectedDirectionsKeyEvent>(_onChangeSelectedDirectionsKey);
    on<_CreateRuleChangeSelectedDirectionsValueEvent>(_onChangeSelectedDirectionsValue);
  }

  FutureOr<void> _onHideInfoCard(
    _CreateRuleHideInfoCardEvent event,
    Emitter<CreateRuleState> emit,
  ) async => emit(state.copyWith(showInfoCard: false));

  FutureOr<void> _onInit(
    _CreateRuleInitEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    try {
      final (
        List<RemoteVpnServerEntity> servers,
        AvailableRoutesResponse availableRoutes,
      ) = await (
        _loadServersUseCase.call(null),
        _getAvailableRoutesUseCase.call(null),
      ).wait;

      final UnmodifiableMapView<String, String>? selectedDirections = event.rule?.routing?.directions == null
          ? null
          : UnmodifiableMapView(event.rule!.routing!.directions);
      emit(
        state.copyWith(
          isLoading: false,
          servers: servers,
          routes: availableRoutes.routes,
          configEntity: event.rule,
          isEditing: event.rule != null,
          ruleName: event.rule?.name ?? "",
          selectedDirections: selectedDirections,
        ),
      );
    } catch (e) {
      // On error, just set loading to false with empty data
      emit(
        state.copyWith(
          isLoading: false,
          servers: [],
          routes: {},
        ),
      );
    }
  }

  FutureOr<void> _onSelectServer(
    _CreateRuleSelectServerEvent event,
    Emitter<CreateRuleState> emit,
  ) {
    final ConfigRequestEntity? configEntity = state.configEntity;
    final ConfigRequestEntity newConfigEntity = ConfigRequestEntity.copyOrCreateFromServer(
      configRequest: configEntity,
      server: event.server,
    );

    emit(
      state.copyWith(
        configEntity: newConfigEntity,
        selectedDirections: newConfigEntity.routing?.directions == null
            ? null
            : UnmodifiableMapView(newConfigEntity.routing!.directions),
      ),
    );
  }

  FutureOr<void> _onExcludeAll(
    _CreateRuleExcludeAllEvent event,
    Emitter<CreateRuleState> emit,
  ) {
    final int randomIndex = Random().nextInt(state.servers.length);
    final RemoteVpnServerEntity server = state.servers[randomIndex];
    final ConfigRequestEntity newConfigEntity = ConfigRequestEntity(
      server: server,
      routing: const RoutingEntity(
        mode: RoutingMode.exclusive,
        geo: {},
      ),
    );
    emit(
      state.copyWith(
        configEntity: newConfigEntity,
        selectedDirections: newConfigEntity.routing?.directions == null
            ? null
            : UnmodifiableMapView(newConfigEntity.routing!.directions),
      ),
    );
  }

  FutureOr<void> _onSelectBypass(
    _CreateRuleSelectBypassEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configEntity = state.configEntity;
    if (configEntity == null) {
      return;
    }
    final RoutingEntity routing =
        configEntity.routing?.copyWith(bypass: event.countryCode.toUpperCase()) ??
        RoutingEntity(
          mode: RoutingMode.inclusive,
          geo: {event.countryCode.toUpperCase(): directOut},
        );
    final ConfigRequestEntity newConfigEntity = configEntity.copyWith(routing: routing);

    emit(
      state.copyWith(
        withBypassField: false,
        configEntity: newConfigEntity,
        selectedDirections: newConfigEntity.routing?.directions == null
            ? null
            : UnmodifiableMapView(newConfigEntity.routing!.directions),
      ),
    );
  }

  FutureOr<void> _onAddBypassField(
    _CreateRuleAddBypassFieldEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    if (state.allBypases.length > (state.configEntity?.routing?.bypasses.length ?? 0)) {
      emit(state.copyWith(withBypassField: true));
    }
  }

  FutureOr<void> _onSaveRule(
    _CreateRuleSaveRuleEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configRequestEntity = state.configEntity;
    if (configRequestEntity == null) {
      return;
    }
    final RemoteVpnServerEntity? server = state.servers.firstWhereOrNull(
      (server) => server.id == configRequestEntity.server.id,
    );
    if (server == null) {
      return;
    }
    emit(state.copyWith(isLoading: true));

    final List<RuleEntity> rules = await _getRulesUseCase.call(null);
    final int index = findMissingNumber(rules.map((r) => r.index).toList());
    final RuleEntity ruleEntity = RuleEntity.fromConfigRequestEntity(
      index: index,
      name: state.ruleName,
      configRequest: configRequestEntity,
      server: server,
    );
    final Either<Failure, void> either = await _saveRuleUseCase.call(ruleEntity);
    either.fold(
      (l) => emit(
        state.copyWith(
          isLoading: false,
          failure: l,
          showMessage: true,
        ),
      ),
      (_) {
        _routingInnerDatasource.routingStream.add(const RoutingEvent.init());
        emit(
          state.copyWith(
            isLoading: false,
            configEntity: null,
            withBypassField: true,
            ruleName: "",
            navigateToRuleList: true,
            selectedDirections: null,
          ),
        );
      },
    );
  }

  FutureOr<void> _onSelectDirectionFrom(
    _CreateRuleSelectDirectionFromEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    emit(state.copyWith(directionFrom: event.countryCode));
  }

  FutureOr<void> _onSelectDirectionTo(
    _CreateRuleSelectDirectionToEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configEntity = state.configEntity;
    final String? directionFrom = state.directionFrom;
    if (configEntity == null || (directionFrom?.isEmpty ?? true)) {
      return;
    }
    final RoutingEntity routing =
        configEntity.routing?.copyWith(direction: (directionFrom!, event.countryCode)) ??
        RoutingEntity(
          mode: RoutingMode.inclusive,
          geo: {directionFrom!.toUpperCase(): event.countryCode},
        );

    final ConfigRequestEntity newConfigEntity = configEntity.copyWith(routing: routing);

    emit(
      state.copyWith(
        configEntity: newConfigEntity,
        withDirectionsFields: false,
        selectedDirections: UnmodifiableMapView(routing.directions),
      ),
    );
  }

  FutureOr<void> _onAddDirectionsFields(
    _CreateRuleAddDirectionsFieldsEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    if (state.directionsFrom.length > (state.configEntity?.routing?.directions.length ?? 0)) {
      emit(state.copyWith(withDirectionsFields: true));
    }
  }

  FutureOr<void> _onEditRule(
    _CreateRuleEditRuleEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    if (state.configEntity is! RuleEntity) {
      return;
    }
    final RuleEntity ruleEntity = (state.configEntity as RuleEntity).copyWith(name: state.ruleName);
    emit(state.copyWith(isLoading: true));
    final Either<Failure, void> either = await _changeRequestConfigUseCase.call(ruleEntity);
    either.fold(
      (l) => emit(
        state.copyWith(
          isLoading: false,
          failure: l,
          showMessage: true,
        ),
      ),
      (_) {
        _routingInnerDatasource.routingStream.add(const RoutingEvent.init());
        emit(
          state.copyWith(
            isLoading: false,
            configEntity: null,
            withBypassField: true,
            ruleName: "",
            navigateToRuleList: true,
            selectedDirections: null,
          ),
        );
      },
    );
    if (_appUser.configRequestEntity is RuleEntity &&
        (_appUser.configRequestEntity as RuleEntity).index == ruleEntity.index) {
      _serversInnerDatasource.serversStream.add(ServicePlanEvent.changeRequestConfig(ruleEntity));
    }
  }

  FutureOr<void> _onDeleteBypass(
    _CreateRuleDeleteBypassEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configRequestEntity = state.configEntity;
    if (configRequestEntity == null) {
      return;
    }
    final RoutingEntity newRouting =
        configRequestEntity.routing?.copyWith(
          excludeVpnTrafficEntity: ExcludeVpnTrafficEntity(
            excludeVpnTraffic: false,
            countryCode: event.countryCode,
          ),
        ) ??
        const RoutingEntity(
          mode: RoutingMode.inclusive,
          geo: {},
        );
    final newRule = configRequestEntity.copyWith(routing: newRouting);
    emit(
      state.copyWith(
        configEntity: newRule,
        selectedDirections: newRule.routing?.directions == null
            ? null
            : UnmodifiableMapView(newRule.routing!.directions),
      ),
    );
  }

  FutureOr<void> _onDeleteDirection(
    _CreateRuleDeleteDirectionEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configRequestEntity = state.configEntity;
    if (configRequestEntity == null) {
      return;
    }

    final Map<String, String> oldGeo = configRequestEntity.routing?.geo ?? {};
    final Map<String, String> newGeo = <String, String>{};
    for (var key in oldGeo.keys) {
      if (key == event.countryCodeFrom && oldGeo[key] == event.countryCodeTo) {
        continue;
      }
      newGeo[key] = oldGeo[key]!;
    }
    final RoutingEntity newRouting =
        configRequestEntity.routing?.copyWith(
          geo: newGeo,
        ) ??
        const RoutingEntity(
          mode: RoutingMode.inclusive,
          geo: {},
        );
    final newRule = configRequestEntity.copyWith(routing: newRouting);
    emit(
      state.copyWith(
        configEntity: newRule,
        selectedDirections: UnmodifiableMapView(newRouting.directions),
      ),
    );
  }

  FutureOr<void> _onChangeName(
    _CreateRuleChangeNameEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    if (state.configEntity is RuleEntity) {
      emit(
        state.copyWith(
          configEntity: (state.configEntity as RuleEntity).copyWith(name: event.name),
          ruleName: event.name ?? "",
        ),
      );
      return;
    }
    emit(state.copyWith(ruleName: event.name ?? ""));
  }

  FutureOr<void> _onChangeSelectedDirectionsKey(
    _CreateRuleChangeSelectedDirectionsKeyEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configRequestEntity = state.configEntity;
    if (configRequestEntity?.routing == null) {
      return;
    }

    final Map<String, String> oldGeo = configRequestEntity!.routing!.geo;
    final Map<String, String> newGeo = <String, String>{};
    for (var key in oldGeo.keys) {
      if (key == event.oldCountry) {
        newGeo[event.newCountry] = oldGeo[key]!;
        continue;
      }
      newGeo[key] = oldGeo[key]!;
    }
    final RoutingEntity newRouting = configRequestEntity.routing!.copyWith(geo: newGeo);
    final newRule = configRequestEntity.copyWith(routing: newRouting);
    emit(
      state.copyWith(
        configEntity: newRule,
        selectedDirections: UnmodifiableMapView(newRouting.directions),
      ),
    );
  }

  FutureOr<void> _onChangeSelectedDirectionsValue(
    _CreateRuleChangeSelectedDirectionsValueEvent event,
    Emitter<CreateRuleState> emit,
  ) async {
    final ConfigRequestEntity? configRequestEntity = state.configEntity;
    if (configRequestEntity?.routing == null) {
      return;
    }

    final Map<String, String> oldGeo = configRequestEntity!.routing!.geo;
    final Map<String, String> newGeo = <String, String>{};
    for (var key in oldGeo.keys) {
      if (oldGeo[key] == event.oldCountry) {
        newGeo[key] = event.newCountry;
        continue;
      }
      newGeo[key] = oldGeo[key]!;
    }
    final RoutingEntity newRouting = configRequestEntity.routing!.copyWith(geo: newGeo);
    final newRule = configRequestEntity.copyWith(routing: newRouting);
    emit(
      state.copyWith(
        configEntity: newRule,
        selectedDirections: UnmodifiableMapView(newRouting.directions),
      ),
    );
  }
}
