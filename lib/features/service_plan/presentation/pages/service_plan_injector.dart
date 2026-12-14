import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:duality/features/service_plan/presentation/pages/service_plan_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ServicePlanInjector extends StatelessWidget {
  const ServicePlanInjector({super.key});

  @override
  Widget build(BuildContext context) {
    print('🔥 ServicePlanBloc ServicePlanInjector: build');
    return BlocProvider(
      create: (_) => getIt<ServicePlanBloc>()..add(const ServicePlanEvent.init()),
      child: const ServicePlanPage(),
    );
  }
}
