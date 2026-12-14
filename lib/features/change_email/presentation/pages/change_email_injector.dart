import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/change_email/presentation/bloc/change_email_bloc.dart';
import 'package:duality/features/change_email/presentation/pages/change_email_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChangeEmailInjector extends StatelessWidget {
  const ChangeEmailInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ChangeEmailBloc>(),
      child: const ChangeEmailPage(),
    );
  }
}
