import 'dart:async';

import 'package:dartz/dartz.dart' hide Free;
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/in_app_purchase/in_app_purchase.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/usecases/delete_profile.dart';
import 'package:duality/features/profile/domain/usecases/get_subscription_type.dart';
import 'package:duality/features/profile/domain/usecases/load_profile.dart';
import 'package:duality/features/profile/domain/usecases/logout.dart';
import 'package:duality/features/profile/domain/entities/subscription_type_entity.dart';
import 'package:duality/features/service_plan/domain/usecases/get_limits.dart';
import 'package:duality/features/service_plan/domain/usecases/update_and_get_adapty_profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'profile_bloc.freezed.dart';
part 'profile_event.dart';
part 'profile_state.dart';

@injectable
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final LogoutUseCase _logoutUseCase;
  final LoadProfileUseCase _loadProfileUseCase;
  final DeleteProfileUseCase _deleteProfileUseCase;
  final GetLimitsUseCase _getLimitsUseCase;
  final GetSubscriptionTypeUseCase _getSubscriptionTypeUseCase;
  final UpdateAndGetAdaptyProfileUseCase _updateAndGetAdaptyProfileUseCase;
  final InAppPurchase _inAppPurchase;

  ProfileBloc(
    this._logoutUseCase,
    this._loadProfileUseCase,
    this._deleteProfileUseCase,
    this._getLimitsUseCase,
    this._getSubscriptionTypeUseCase,
    this._updateAndGetAdaptyProfileUseCase,
    this._inAppPurchase,
  ) : super(const Initial()) {
    on<_ProfileDeleteEvent>(_onDelete);
    on<_ProfileLogoutEvent>(_onLogout);
    on<_ProfileLoadEvent>(_onLoad);
    on<_ProfileSwitchMessageEvent>(_onSwitchMessage);
    on<_RefreshProfileEvent>(_onRefreshProfile);
    on<_RefreshLimitsEvent>(_onRefreshLimits);
    on<_MarkAccountSuspendedEvent>(_onMarkAccountSuspended);
  }

  FutureOr<void> _onLoad(
    _ProfileLoadEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      final (
        ProfileEntity profile,
        LimitsEntity limitsEntity,
        _,
      ) = await (
        _loadProfileUseCase.call(null),
        _getLimitsUseCase.call(null),
        _inAppPurchase.init(),
      ).wait;

      final subscriptionType = _getSubscriptionTypeUseCase.call(
        GetSubscriptionTypeParams(
          profile: profile,
          limits: limitsEntity,
        ),
      );
      emit(
        Account(
          profile: profile,
          limits: limitsEntity,
          subscriptionName: _inAppPurchase.subscriptionName,
          subscriptionType: subscriptionType,
        ),
      );

      // SRP: Update Adapty profile after successful profile load
      // DIP: Depends on use case abstraction
      // Clean Architecture: UI -> Bloc -> UseCase -> Service
      _updateAdaptyProfile(profile);
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      emit(
        Account(
          failure: failure,
          showMessage: true,
          limits: null,
          subscriptionName: _inAppPurchase.subscriptionName,
          subscriptionType: null,
        ),
      );
    }
  }

  /// Update Adapty customer ID and profile (non-blocking)
  /// SRP: Single responsibility - sync user with Adapty
  /// Called after profile load/refresh
  void _updateAdaptyProfile(ProfileEntity profile) {
    // Run asynchronously without blocking the UI
    Future.microtask(() async {
      try {
        await _updateAndGetAdaptyProfileUseCase.call(profile);
      } catch (e) {
        // Silent failure - Adapty sync is not critical for app functionality
        // Could add logging here if needed
      }
    });
  }

  FutureOr<void> _onLogout(
    _ProfileLogoutEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! Account) {
      return;
    }
    final account = state as Account;
    emit(account.copyWith(isLoading: true));
    final Either<Failure, void> either = await _logoutUseCase.call(null);
    either.fold(
      (l) => emit(account.copyWith(failure: l)),
      (r) {},
    );
  }

  FutureOr<void> _onDelete(
    _ProfileDeleteEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! Account) {
      return;
    }
    final account = state as Account;
    emit(account.copyWith(isLoading: true));
    final Either<Failure, void> either = await _deleteProfileUseCase.call(null);
    either.fold(
      (l) => emit(account.copyWith(failure: l)),
      (r) {},
    );
  }

  FutureOr<void> _onSwitchMessage(
    _ProfileSwitchMessageEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! Account) {
      return;
    }
    final account = state as Account;
    emit(account.copyWith(showMessage: !account.showMessage));
  }

  /// Refresh profile data from server (DRY: reuses LoadProfileUseCase)
  FutureOr<void> _onRefreshProfile(
    _RefreshProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! Account) {
      return;
    }
    final account = state as Account;

    try {
      final ProfileEntity profile = await _loadProfileUseCase.call(null);
      final subscriptionType = _getSubscriptionTypeUseCase.call(
        GetSubscriptionTypeParams(
          profile: profile,
          limits: account.limits,
        ),
      );
      emit(
        account.copyWith(
          profile: profile,
          subscriptionType: subscriptionType,
        ),
      );

      // SRP: Update Adapty profile after successful refresh
      // DIP: Depends on use case abstraction
      _updateAdaptyProfile(profile);
    } catch (e) {
      // Silent failure - don't update UI for background refresh
      // Could add logging here
    }
  }

  /// Refresh limits data from server (DRY: reuses GetLimitsUseCase)
  FutureOr<void> _onRefreshLimits(
    _RefreshLimitsEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! Account) {
      return;
    }
    final account = state as Account;

    try {
      final LimitsEntity limits = await _getLimitsUseCase.call(null);
      // Recalculate subscription type with new limits
      final subscriptionType = account.profile != null
          ? _getSubscriptionTypeUseCase.call(
              GetSubscriptionTypeParams(
                profile: account.profile!,
                limits: limits,
              ),
            )
          : null;
      emit(
        account.copyWith(
          limits: limits,
          subscriptionType: subscriptionType,
        ),
      );
    } catch (e) {
      // Silent failure - don't update UI for background refresh
    }
  }

  /// Mark account as suspended locally (no API call needed - already suspended on server)
  /// SRP: Single responsibility - update suspension status
  FutureOr<void> _onMarkAccountSuspended(
    _MarkAccountSuspendedEvent event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! Account) {
      return;
    }
    final account = state as Account;

    // If no limits exist, we can't mark as suspended
    if (account.limits == null) {
      return;
    }

    // Create updated limits with isSuspended = true
    final updatedLimits = LimitsEntity(
      isOnline: account.limits!.isOnline,
      isSuspended: true,
      limits: account.limits!.limits,
    );

    emit(account.copyWith(limits: updatedLimits));
  }
}
