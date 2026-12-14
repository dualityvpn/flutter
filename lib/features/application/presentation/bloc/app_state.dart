part of 'app_bloc.dart';

@freezed
sealed class AppState with _$AppState {
  const factory AppState.initial({
    @Default(Locale('en')) Locale locale,
    final AppEffect? appEffect,
  }) = _Initial;
}
