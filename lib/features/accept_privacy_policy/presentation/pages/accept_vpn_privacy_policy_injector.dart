import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/accept_privacy_policy/presentation/bloc/accept_privacy_policy_bloc.dart';
import 'package:duality/features/accept_privacy_policy/presentation/pages/accept_vpn_privacy_policy_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AcceptVpnPrivacyPolicyInjector extends StatelessWidget {
  const AcceptVpnPrivacyPolicyInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => getIt<AcceptPrivacyPolicyBloc>(), child: const AcceptVpnPrivacyPolicyPage());
  }
}
