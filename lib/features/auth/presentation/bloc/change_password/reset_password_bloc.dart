import 'dart:async';

import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/auth/domain/usecases/reset_password.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'reset_password_bloc.freezed.dart';
part 'reset_password_event.dart';
part 'reset_password_state.dart';

@injectable
class ResetPasswordBloc extends Bloc<ResetPasswordEvent, ResetPasswordState> {
  final ResetPasswordUseCase _resetPasswordUseCase;
  ResetPasswordBloc(
    this._resetPasswordUseCase,
  ) : super(const _Initial()) {
    on<_ResetPasswordSendMailEvent>(_onSendMail);
    on<_ResetPasswordSwitchMessageEvent>(_onSwitchMessage);
  }

  FutureOr<void> _onSendMail(
    _ResetPasswordSendMailEvent event,
    Emitter<ResetPasswordState> emit,
  ) async {
    if (state.mailWasSent) return;
    emit(state.copyWith(isLoading: false));

    try {
      await _resetPasswordUseCase.call(event.email);
      emit(
        state.copyWith(
          isLoading: false,
          failure: null,
          mailWasSent: true,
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

  FutureOr<void> _onSwitchMessage(
    _ResetPasswordSwitchMessageEvent event,
    Emitter<ResetPasswordState> emit,
  ) async => emit(state.copyWith(showMessage: !state.showMessage));
}
