import 'dart:async';

import 'package:duality/features/accept_privacy_policy/domain/usecases/accept_privacy_policy.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'accept_privacy_policy_bloc.freezed.dart';
part 'accept_privacy_policy_event.dart';
part 'accept_privacy_policy_state.dart';

@injectable
class AcceptPrivacyPolicyBloc extends Bloc<AcceptPrivacyPolicyEvent, AcceptPrivacyPolicyState> {
  final AcceptPrivacyPolicyUseCase _acceptPrivacyPolicyUseCase;
  AcceptPrivacyPolicyBloc(this._acceptPrivacyPolicyUseCase) : super(const _Initial()) {
    on<_AcceptPrivacyPolicyAcceptEvent>(_onAccept);
  }

  FutureOr<void> _onAccept(
    _AcceptPrivacyPolicyAcceptEvent event,
    Emitter<AcceptPrivacyPolicyState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    try {
      final bool result = await _acceptPrivacyPolicyUseCase.call(null);
      emit(state.copyWith(isLoading: false, isAccepted: result));
    } catch (e) {
      emit(state.copyWith(isLoading: false));
    }
  }
}
