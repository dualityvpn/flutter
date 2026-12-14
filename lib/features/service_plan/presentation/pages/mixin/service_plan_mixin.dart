part of 'package:duality/features/service_plan/presentation/pages/service_plan_page.dart';

mixin ServicePlanMixin on State<ServicePlanPage> {
  late final GlobalKey _dialogKey;
  late final ServicePlanBloc _bloc;
  late final GlobalKey<ScaffoldState> _scaffoldKey;
  late final PaywallPresentationService _paywallService;

  @override
  void initState() {
    super.initState();
    _dialogKey = GlobalKey();
    _bloc = context.read<ServicePlanBloc>();
    _scaffoldKey = GlobalKey();
    _paywallService = getIt<PaywallPresentationService>();
  }

  bool listenWhen(
    ServicePlanState p,
    ServicePlanState c,
  ) =>
      p.showMessage != c.showMessage && c.showMessage ||
      p.internetStatus != c.internetStatus ||
      p.showAcceptVpnPrivacyPolicyPage != c.showAcceptVpnPrivacyPolicyPage &&
          c.failure is NoVpnPrivacyPolicyFailure &&
          c.showAcceptVpnPrivacyPolicyPage ||
      p.shouldUpdateSubscriptionInfo != c.shouldUpdateSubscriptionInfo && c.shouldUpdateSubscriptionInfo;

  void listener(
    BuildContext context,
    ServicePlanState state,
  ) {
    if (state.failure is NoVpnPrivacyPolicyFailure) {
      _hideAcceptVpnPrivacyPolicyPage();
      context.pushNamed(AppRoutes.acceptVpnPrivacyPolicy.name);
      return;
    }
    if (state.internetStatus == InternetStatus.connected && _dialogKey.currentContext != null) {
      context.pop();
    }
    if (state.failure is NoInternetFailure) {
      showDialog(
        context: context,
        barrierColor: Colors.transparent,
        builder: (context) => NoInternetConnection(key: _dialogKey),
      );
      return;
    }
    if (state.shouldUpdateSubscriptionInfo) {
      if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
        _scaffoldKey.currentState?.closeDrawer();
      }
      _bloc.add(const ServicePlanEvent.updateSubscriptionInfo());
      return;
    }

    _bloc.add(const ServicePlanEvent.switchMessage());
    final String? message = state.failure?.getMessage(context);
    if (message?.isEmpty ?? true) {
      return;
    }
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => ErrorAlertDialog(
        title: message,
      ),
    );
  }

  void _connect() => _bloc.add(const ServicePlanEvent.connect());

  void _disconnect() => _bloc.add(const ServicePlanEvent.disconnect());

  void _hideAcceptVpnPrivacyPolicyPage() => _bloc.add(const ServicePlanEvent.hideAcceptVpnPrivacyPolicy());

  VoidCallback? switchVpn({
    required ConfigRequestEntity? configEntity,
    required VpnConnectionType vpnConnectionType,
    required bool isPremium,
    required bool isSuspended,
  }) {
    if (configEntity == null) {
      return null;
    }
    switch (vpnConnectionType) {
      case VpnConnectionType.disconnecting:
      case VpnConnectionType.connecting:
        return null;
      case VpnConnectionType.disconnected:
        // Free users: check via canPerformConnect (shows paywall on odd attempts)
        if (!isPremium) {
          return () => _handleFreeUserConnect();
        }
        // Premium users connect directly
        return _connect;
      case VpnConnectionType.connected:
        return _disconnect;
    }
  }

  Future<void> _handleFreeUserConnect() async {
    final canConnect = await _paywallService.canPerformConnect();
    if (canConnect) {
      _connect();
    }
    // If false, paywall was shown - onPaywallDismissed callback will trigger connect
  }
}
