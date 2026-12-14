import 'dart:async';

import 'package:duality/features/application/presentation/bloc/app_lifecycle_event.dart';
import 'package:injectable/injectable.dart';

@singleton
class LifecycleInnerDatasource {
  final StreamController<AppLifecycleEvent> lifecycleStream = StreamController.broadcast();
  Stream<AppLifecycleEvent> get onStream => lifecycleStream.stream;
}
