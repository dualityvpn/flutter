import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_lifecycle_event.freezed.dart';

@freezed
sealed class AppLifecycleEvent with _$AppLifecycleEvent {
  const factory AppLifecycleEvent.change({
    required AppLifecycleState state,
  }) = _AppLifecycleEventChangeEvent;
}
