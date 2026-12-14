import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/change_password/presentation/bloc/change_password_bloc.dart';
import 'package:duality/features/change_password/presentation/pages/change_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChangePasswordInjector extends StatelessWidget {
  const ChangePasswordInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ChangePasswordBloc>(),
      child: const ChangePasswordPage(),
    );
  }
}
