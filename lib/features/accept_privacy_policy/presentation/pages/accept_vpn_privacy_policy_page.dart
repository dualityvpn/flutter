import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/features/accept_privacy_policy/presentation/bloc/accept_privacy_policy_bloc.dart';
import 'package:duality/features/shared/presentation/widgets/custom_app_bar.dart';
import 'package:duality/features/shared/presentation/widgets/page_body.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

part 'package:duality/features/accept_privacy_policy/presentation/pages/mixin/accept_vpn_privacy_policy_page_mixin.dart';

class AcceptVpnPrivacyPolicyPage extends StatefulWidget {
  const AcceptVpnPrivacyPolicyPage({super.key});

  @override
  State<AcceptVpnPrivacyPolicyPage> createState() => _AcceptVpnPrivacyPolicyPageState();
}

class _AcceptVpnPrivacyPolicyPageState extends State<AcceptVpnPrivacyPolicyPage> with AcceptVpnPrivacyPolicyPageMixin {
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppThemes.blackAndWhite,
      child: Scaffold(
        appBar: CustomAppBar(
          title: Text(S.current.policyAcceptanceVpnTitle),
          isSubroute: true,
          leadingColor: AppColors.textBlack,
        ),
        body: BlocConsumer<AcceptPrivacyPolicyBloc, AcceptPrivacyPolicyState>(
          listenWhen: listenWhen,
          listener: listener,
          builder: (context, state) {
            return PageBody(
              fit: StackFit.expand,
              isLoading: state.isLoading || isLoading,
              child: Container(
                color: AppColors.white,
                child: WebViewWidget(controller: controller),
              ),
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: 16.0,
            ),
            child: Row(
              spacing: 12.0,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: decline,
                    child: Text(S.current.commonDecline),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: accept,
                    child: Text(S.current.policyAcceptanceButtonAccept),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
