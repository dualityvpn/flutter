import 'package:duality/core/di/injectable.dart';
import 'package:duality/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:duality/features/notifications/presentation/pages/notifications_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationsInjector extends StatelessWidget {
  const NotificationsInjector({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<NotificationsBloc>(),
      child: const NotificationsPage(),
    );
  }
}
