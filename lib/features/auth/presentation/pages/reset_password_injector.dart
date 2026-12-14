import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/auth/presentation/bloc/change_password/reset_password_bloc.dart';
import 'package:duality/features/auth/presentation/pages/reset_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ResetPasswordInjector extends StatelessWidget {
  const ResetPasswordInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<ResetPasswordBloc>(),
      child: const ResetPasswordPage(),
    );
  }
}
