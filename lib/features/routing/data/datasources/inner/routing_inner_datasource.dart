import 'dart:async';

import 'package:duality/features/routing/presentation/bloc/routing/routing_bloc.dart';
import 'package:injectable/injectable.dart';

@singleton
class RoutingInnerDatasource {
  final StreamController<RoutingEvent> routingStream = StreamController.broadcast();
  Stream<RoutingEvent> get onStream => routingStream.stream;
}
