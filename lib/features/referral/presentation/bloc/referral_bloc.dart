import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/referral/data/models/referral_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'referral_event.dart';
part 'referral_state.dart';
part 'referral_bloc.freezed.dart';

@injectable
class ReferralBloc extends Bloc<ReferralEvent, ReferralState> {
  final ReferralService _referralService;
  final LoggerService _logger;

  ReferralBloc(
    this._referralService,
    this._logger,
  ) : super(const ReferralState.initial()) {
    on<_Started>(_onStarted);
    on<_LoadDeferredRewards>(_onLoadDeferredRewards);
    on<_ClaimReward>(_onClaimReward);
  }

  Future<void> _onStarted(_Started event, Emitter<ReferralState> emit) async {
    add(const ReferralEvent.loadDeferredRewards());
  }

  Future<void> _onLoadDeferredRewards(
    _LoadDeferredRewards event,
    Emitter<ReferralState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      final rewards = await _referralService.getDeferredRewards();
      emit(state.copyWith(
        deferredRewards: rewards,
        isLoading: false,
      ));
    } catch (e) {
      _logger.handle(e, msg: 'Failed to load deferred rewards');
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load invited users',
      ));
    }
  }

  Future<void> _onClaimReward(
    _ClaimReward event,
    Emitter<ReferralState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      final response = await _referralService.claimDeferredReward(event.rewardId);
      if (response != null && response.success) {
        // Reload rewards after claiming
        add(const ReferralEvent.loadDeferredRewards());
      } else {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to claim reward',
        ));
      }
    } catch (e) {
      _logger.handle(e, msg: 'Failed to claim reward');
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to claim reward',
      ));
    }
  }
}
