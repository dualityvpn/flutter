import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/routing/presentation/bloc/routing/routing_bloc.dart';
import 'package:duality/features/routing/presentation/pages/rules_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RulesInjector extends StatelessWidget {
  const RulesInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RoutingBloc>()..add(const RoutingEvent.init()),
      child: const RulesPage(),
    );
  }
}
