import 'dart:async';

import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/navigation/app_router.dart';
import 'package:duality/core/services/app_link/app_link_service.dart';
import 'package:duality/core/services/fcm/app_fcm.dart';
import 'package:duality/core/services/fcm/model/push_notification_item.dart';
import 'package:duality/core/services/fcm/model/push_notification_type.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/core/theme/app_themes.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/data/datasources/lifecycle_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/application/presentation/bloc/app_effect.dart';
import 'package:duality/features/application/presentation/bloc/app_lifecycle_event.dart';
import 'package:duality/features/routing/data/datasources/inner/routing_inner_datasource.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

part 'package:duality/features/application/presentation/app_mixin.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver, AppMixin {
  @override
  Widget build(BuildContext context) => BlocConsumer<AppBloc, AppState>(
    listenWhen: listenWhen,
    listener: listener,
    buildWhen: (previous, current) => previous.locale != current.locale,
    builder: (context, state) => MaterialApp.router(
      title: 'Duality VPN',
      routerConfig: _appRouter.router,
      theme: AppThemes.light,
      localizationsDelegates: [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      locale: state.locale,
    ),
  );
}
