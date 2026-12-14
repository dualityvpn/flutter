part of 'app_bloc.dart';

@freezed
sealed class AppEvent with _$AppEvent {
  const factory AppEvent.init() = _AppInitEvent;

  const factory AppEvent.switchNavigation(AppRoutes initialLocation) = _AppSwitchNavigationEvent;

  const factory AppEvent.changeLocale(Locale locale) = _AppChangeLocaleEvent;

  const factory AppEvent.logout() = _AppLogoutEvent;

  const factory AppEvent.initializeAuthenticatedApp() = _InitializeAuthenticatedAppEvent;
}
