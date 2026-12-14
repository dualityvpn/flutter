import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/servers/presentation/bloc/servers_bloc.dart';
import 'package:duality/features/servers/presentation/pages/servers_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ServersInjector extends StatelessWidget {
  const ServersInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ServersBloc>()..add(const ServersEvent.load()),
      child: const ServersPage(),
    );
  }
}
