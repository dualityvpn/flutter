import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/change_password/domain/usecases/change_password.dart';
import 'package:duality/features/profile/data/models/change_password_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'change_password_bloc.freezed.dart';
part 'change_password_event.dart';
part 'change_password_state.dart';

@injectable
class ChangePasswordBloc extends Bloc<ChangePasswordEvent, ChangePasswordState> {
  final ChangePasswordUseCase _changePasswordUseCase;
  ChangePasswordBloc(this._changePasswordUseCase) : super(const _Initial()) {
    on<_ChangePasswordSwitchMessageEvent>(_onSwitchMessage);
    on<_ChangePasswordChangeEvent>(_onChange);
  }

  FutureOr<void> _onSwitchMessage(
    _ChangePasswordSwitchMessageEvent event,
    Emitter<ChangePasswordState> emit,
  ) async => emit(state.copyWith(showMessage: !state.showMessage));

  FutureOr<void> _onChange(
    _ChangePasswordChangeEvent event,
    Emitter<ChangePasswordState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final Either<Failure, void> either = await _changePasswordUseCase.call(event.changePasswordModel);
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
