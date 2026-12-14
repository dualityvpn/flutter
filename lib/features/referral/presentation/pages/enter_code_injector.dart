import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/referral/presentation/bloc/enter_code/enter_code_bloc.dart';
import 'package:duality/features/referral/presentation/pages/enter_code_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EnterCodeInjector extends StatelessWidget {
  const EnterCodeInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<EnterCodeBloc>(),
      child: const EnterCodePage(),
    );
  }
}
