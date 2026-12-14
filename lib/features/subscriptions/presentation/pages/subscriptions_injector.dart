import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/subscriptions/presentation/bloc/subscriptions_bloc.dart';
import 'package:duality/features/subscriptions/presentation/pages/subscriptions_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SubscriptionsInjector extends StatelessWidget {
  const SubscriptionsInjector({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<SubscriptionsBloc>()..add(const SubscriptionsEvent.loadProducts()),
    child: const SubscriptionsPage(),
  );
}
