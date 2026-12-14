import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'notifications_bloc.freezed.dart';
part 'notifications_event.dart';
part 'notifications_state.dart';

@injectable
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc() : super(const _Initial()) {
    on<_NotificationsSwitchEvent>(_onNotificationsSwitch);
  }
  FutureOr<void> _onNotificationsSwitch(
    _NotificationsSwitchEvent event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(enabled: !state.enabled));
  }
}
