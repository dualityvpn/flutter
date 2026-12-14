import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/change_email/domain/usecases/change_email.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'change_email_bloc.freezed.dart';
part 'change_email_event.dart';
part 'change_email_state.dart';

@injectable
class ChangeEmailBloc extends Bloc<ChangeEmailEvent, ChangeEmailState> {
  final ChangeEmailUseCase _changeEmailUseCase;
  ChangeEmailBloc(this._changeEmailUseCase) : super(const _Initial()) {
    on<_ChangeEmailSwitchMessageEvent>(_onSwitchMessage);
    on<_ChangeEmailChangeEvent>(_onChange);
  }

  FutureOr<void> _onSwitchMessage(
    _ChangeEmailSwitchMessageEvent event,
    Emitter<ChangeEmailState> emit,
  ) async => emit(state.copyWith(showMessage: !state.showMessage));

  FutureOr<void> _onChange(
    _ChangeEmailChangeEvent event,
    Emitter<ChangeEmailState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final Either<Failure, void> either = await _changeEmailUseCase.call(event.email);
    either.fold(
      (l) => emit(
        state.copyWith(
          failure: l,
          showMessage: true,
        ),
      ),
      (_) => emit(
        state.copyWith(
          isLoading: false,
          failure: null,
        ),
      ),
    );
  }
}
