import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/network/presentation/bloc/network_bloc.dart';
import 'package:duality/features/network/presentation/pages/network_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NetworkInjector extends StatelessWidget {
  const NetworkInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<NetworkBloc>()..add(const NetworkEvent.init()),
      child: const NetworkPage(),
    );
  }
}
