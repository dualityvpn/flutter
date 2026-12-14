import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/language/presentation/bloc/language_bloc.dart';
import 'package:duality/features/language/presentation/pages/language_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LanguageInjector extends StatelessWidget {
  const LanguageInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LanguageBloc>(),
      child: const LanguagePage(),
    );
  }
}
