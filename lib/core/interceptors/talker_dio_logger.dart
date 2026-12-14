import 'package:injectable/injectable.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';
import 'package:talker_flutter/talker_flutter.dart';

@singleton
class TalkerInerceptor extends TalkerDioLogger {
  final Talker talker;
  TalkerInerceptor(this.talker)
    : super(
        talker: talker,
        settings: const TalkerDioLoggerSettings(
          printRequestHeaders: true,
          printResponseMessage: true,
        ),
      );
}
