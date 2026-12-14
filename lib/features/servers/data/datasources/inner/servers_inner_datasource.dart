import 'dart:async';

import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:injectable/injectable.dart';

@singleton
class ServersInnerDatasource {
  final StreamController<ServicePlanEvent> serversStream = StreamController.broadcast();
  Stream<ServicePlanEvent> get onStream => serversStream.stream;
}
