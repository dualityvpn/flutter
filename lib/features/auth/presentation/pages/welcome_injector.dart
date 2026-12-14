import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/auth/presentation/bloc/welcome/welcome_bloc.dart';
import 'package:duality/features/auth/presentation/pages/welcome_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WelcomeInjector extends StatelessWidget {
  const WelcomeInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<WelcomeBloc>()..add(const WelcomeEvent.init()),
      child: const WelcomePage(),
    );
  }
}
