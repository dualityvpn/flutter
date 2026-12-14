part of 'package:duality/features/application/presentation/app.dart';

mixin AppMixin on State<App>, WidgetsBindingObserver {
  late final LifecycleInnerDatasource _lifecycleInnerDatasource;
  late final ServersInnerDatasource _serversInnerDatasource;
  late final AppInnerDatasource _appInnerDatasource;
  late final RoutingInnerDatasource _routingInnerDatasource;
  late final AppFCM _appFcm;
  late final AppRouter _appRouter;
  late final WidgetsBinding _widgetsBinding;
  late final LoggerService _loggerService;
  late final VPNInteractor _vpnInteractor;
  late final AppLinkService _appLinkService;
  StreamSubscription? _deeplinkSubscription;

  @override
  void initState() {
    super.initState();
    _widgetsBinding = WidgetsBinding.instance;
    _lifecycleInnerDatasource = getIt<LifecycleInnerDatasource>();
    _appFcm = getIt<AppFCM>();
    _appInnerDatasource = getIt<AppInnerDatasource>();
    _serversInnerDatasource = getIt<ServersInnerDatasource>();
    _routingInnerDatasource = getIt<RoutingInnerDatasource>();
    _appRouter = getIt<AppRouter>();
    _loggerService = getIt<LoggerService>();
    _vpnInteractor = getIt<VPNInteractor>();
    _appLinkService = getIt<AppLinkService>();
    _widgetsBinding.addPostFrameCallback(postFrameCallback);
    _widgetsBinding.addObserver(this);
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    _lifecycleInnerDatasource.lifecycleStream.add(AppLifecycleEvent.change(state: state));
    if (state == AppLifecycleState.detached || state == AppLifecycleState.inactive) {
      _loggerService.handle('App lifecycle: $state - saving critical state');
      _saveVpnStateBeforeBackground();
    }
  }

  bool listenWhen(AppState previous, AppState current) => current.appEffect != null;

  void listener(BuildContext context, AppState state) {
    switch (state.appEffect) {
      case Navigate(route: final route):
        _appRouter.router.goNamed(route.name);
        break;
      case SubscribeToPushNotifications():
        _appFcm.subscribe(onForeground, onTap);
        break;
    }
  }

  void onForeground(PushNotificationItem push) {
    print('push $push');
    handlePushNotification(push);
  }

  void onTap(PushNotificationItem push) {
    // context.push(/route);
    print('push $push');
    handlePushNotification(push);
  }

  Future<void> handlePushNotification(PushNotificationItem push) async {
    if (push.data == null) return;

    try {
      final notificationType = PushNotificationType.fromNotificationData(push.data!);

      switch (notificationType) {
        case RemoteUpdateNotification(:final endpoint):
          _appFcm.saveEndpoint(endpoint);
        case AccountSuspendedNotification():
          print('🚫 Push: Account suspended - updating subscription info');
          _serversInnerDatasource.serversStream.add(const ServicePlanEvent.updateSubscriptionInfo());
          break;

        case LimitUpdatedNotification():
          print('📊 Push: Limits updated - refreshing from server');
          _serversInnerDatasource.serversStream.add(const ServicePlanEvent.updateSubscriptionInfo());
          break;

        case AccountUpdatedNotification():
          print('👤 Push: Account updated - refreshing data');
          _serversInnerDatasource.serversStream.add(const ServicePlanEvent.updateSubscriptionInfo());
          break;

        case UnknownNotification(:final key):
          print('⚠️ Push: Unknown notification type: $key');
          break;
      }
    } catch (e) {
      print('❌ Push: Error handling push notification: $e');
    }
  }

  void postFrameCallback(Duration duration) {
    _deeplinkSubscription = _appLinkService.appLinks.uriLinkStream.listen((uri) {
      debugPrint('🔗 Deeplink received: $uri');
      _appLinkService.uriLinkListener(_appRouter.router, uri: uri);
    });
  }

  // TODO: there should probably be some logic here - for now these are just prints
  Future<void> _saveVpnStateBeforeBackground() async {
    try {
      await _vpnInteractor.saveCurrentState();
      await savePendingConfigs();
      debugPrint('VPN state saved before backgrounding');
    } catch (e) {
      debugPrint('Failed to save VPN state: $e');
    }
  }

  // TODO: savePendingConfigs
  Future<void> savePendingConfigs() async {
    try {
      debugPrint('Pending configs saved');
    } catch (e) {
      debugPrint('Failed to save pending configs: $e');
    }
  }

  @override
  void dispose() {
    // dispose() must stay synchronous and end with super.dispose() — an async
    // dispose defers super.dispose() past the framework's assertion and blew
    // up E2E teardown (along with _appInnerDatasource never being initialized
    // in initState).
    _widgetsBinding.removeObserver(this);
    _deeplinkSubscription?.cancel();
    unawaited(_lifecycleInnerDatasource.lifecycleStream.close());
    unawaited(_serversInnerDatasource.serversStream.close());
    unawaited(_appInnerDatasource.appStream.close());
    unawaited(_routingInnerDatasource.routingStream.close());
    unawaited(_appFcm.dispose());
    super.dispose();
  }
}
