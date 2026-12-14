part of 'package:duality/features/accept_privacy_policy/presentation/pages/accept_vpn_privacy_policy_page.dart';

mixin AcceptVpnPrivacyPolicyPageMixin on State<AcceptVpnPrivacyPolicyPage> {
  late final AcceptPrivacyPolicyBloc _bloc;
  late final WebViewController controller;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<AcceptPrivacyPolicyBloc>();
    controller = WebViewController();
    final uri = Uri.tryParse(EnvironmentConstants.vpnPrivacyPolicyUrl);
    if (uri == null) {
      return;
    }
    prepareController(uri: uri);
  }

  bool listenWhen(AcceptPrivacyPolicyState p, AcceptPrivacyPolicyState c) =>
      p.isAccepted != c.isAccepted && c.isAccepted;

  void listener(BuildContext context, AcceptPrivacyPolicyState state) {
    if (state.isAccepted) {
      context.pop();
    }
  }

  Future<void> prepareController({required Uri uri}) async {
    isLoading = true;
    setState(() {});
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.loadRequest(uri);
    isLoading = false;
    setState(() {});
  }

  void decline() => context.pop();

  void accept() => _bloc.add(const AcceptPrivacyPolicyEvent.accept());
}
