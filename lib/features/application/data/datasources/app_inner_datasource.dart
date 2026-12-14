import 'dart:async';

import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:injectable/injectable.dart';

@singleton
class AppInnerDatasource {
  final StreamController<AppEvent> appStream = StreamController.broadcast();
  Stream<AppEvent> get onStream => appStream.stream;
}
