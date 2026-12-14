import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/auth/presentation/bloc/login_by_email/login_by_email_bloc.dart';
import 'package:duality/features/auth/presentation/pages/welcome_back_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WelcomeBackInjector extends StatelessWidget {
  const WelcomeBackInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LoginByEmailBloc>(),
      child: const WelcomeBackPage(),
    );
  }
}
