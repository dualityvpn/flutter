import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/location/touch_service.dart';
import 'package:duality/core/services/vpn/vpn_service.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/servers/domain/usecases/change_request_config.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/entities/exclude_vpn_traffic_entity.dart';
import 'package:duality/features/service_plan/domain/entities/routing_entity.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'network_bloc.freezed.dart';
part 'network_event.dart';
part 'network_state.dart';

@injectable
class NetworkBloc extends Bloc<NetworkEvent, NetworkState> {
  final VpnService _vpnService;
  final ChangeRequestConfigUseCase _changeRequestConfigUseCase;
  final ServersInnerDatasource _serversInnerDatasource;
  final TouchService _touchService;
  final AppUser _appUser;

  NetworkBloc(
    this._vpnService,
    this._changeRequestConfigUseCase,
    this._serversInnerDatasource,
    this._touchService,
    this._appUser,
  ) : super(const _Initial()) {
    on<_NetworkSwitchExcludeVpnTrafficEvent>(_onSwitchExcludeVpnTraffic);
    on<_NetworkSwitchInternetStatusBarEvent>(_onSwitchInternetStatusBar);
    on<_NetworkInitEvent>(_onInit);
  }

  FutureOr<void> _onInit(
    _NetworkInitEvent event,
    Emitter<NetworkState> emit,
  ) async {
    String? countryCode = _touchService.countryCode;

    // TouchService.init() is fired once at app startup from ServicePlanBloc and swallows errors.
    // If the country is still unknown, ask the backend again each time the screen opens (iOS does
    // the same). When it stays unknown the switch is disabled: no rule is made for a guessed country.
    if (countryCode == null) {
      emit(state.copyWith(isLoading: true));
      await _touchService.init();
      countryCode = _touchService.countryCode;
    }

    final ConfigRequestEntity? configRequestEntity = _appUser.configRequestEntity;

    // Settings enabled if we have config and country code (regardless of VPN state)
    final bool settingsEnabled = configRequestEntity != null &&
                                  (countryCode?.isNotEmpty ?? false) &&
                                  configRequestEntity is! RuleEntity;

    if (configRequestEntity == null || (countryCode?.isEmpty ?? true)) {
      emit(
        state.copyWith(
          isLoading: false,
          settingsEnabled: false,
          countryCode: countryCode,
        ),
      );
      return;
    }
    final bool excludeVpnTraffic = configRequestEntity.getExcludeVpnTraffic(countryCode!);
    emit(
      state.copyWith(
        isLoading: false,
        settingsEnabled: settingsEnabled,
        countryCode: countryCode,
        excludeVpnTraffic: excludeVpnTraffic,
      ),
    );
  }

  FutureOr<void> _onSwitchExcludeVpnTraffic(
    _NetworkSwitchExcludeVpnTrafficEvent event,
    Emitter<NetworkState> emit,
  ) async {
    final bool isLoading = state.isLoading;
    if (isLoading) {
      return;
    }
    emit(state.copyWith(isLoading: true));
    if (_appUser.configRequestEntity == null) {
      return;
    }
    final ConfigRequestEntity? configRequestEntity = _appUser.configRequestEntity;
    final String? countryCode = state.countryCode;
    if (configRequestEntity == null || (countryCode?.isEmpty ?? true)) {
      emit(state.copyWith(isLoading: false));
      return;
    }
    final ExcludeVpnTrafficEntity excludeVpnTrafficEntity = ExcludeVpnTrafficEntity(
      excludeVpnTraffic: !state.excludeVpnTraffic,
      countryCode: countryCode!,
    );
    final RoutingEntity newRouting = configRequestEntity.routing == null
        ? RoutingEntity.fromExcludeVpnTraffic(excludeVpnTrafficEntity)
        : configRequestEntity.routing!.copyWith(excludeVpnTrafficEntity: excludeVpnTrafficEntity);

    final ConfigRequestEntity newConfigRequestEntity = configRequestEntity.copyWith(routing: newRouting);
    final Either<Failure, void> either = await _changeRequestConfigUseCase.call(newConfigRequestEntity);
    either.fold(
      (l) => emit(
        state.copyWith(
          isLoading: false,
          showMessage: true,
          failure: l,
        ),
      ),
      (r) {
        emit(
          state.copyWith(
            isLoading: false,
            excludeVpnTraffic: excludeVpnTrafficEntity.excludeVpnTraffic,
          ),
        );
        _serversInnerDatasource.serversStream.add(ServicePlanEvent.changeRequestConfig(newConfigRequestEntity));
      },
    );
  }

  FutureOr<void> _onSwitchInternetStatusBar(
    _NetworkSwitchInternetStatusBarEvent event,
    Emitter<NetworkState> emit,
  ) async {
    emit(state.copyWith(internetStatusBar: !state.internetStatusBar));
  }
}
