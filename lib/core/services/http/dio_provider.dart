import 'package:dio/dio.dart';
import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/interceptors/talker_dio_logger.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Plain Dio provider with NO interceptors (except logger in dev).
///
/// Matches iOS plainNetworkManager - used for:
/// - Fetching encrypted config from gist
/// - Other requests that shouldn't use endpoint fallback or auth
@lazySingleton
class DioProvider {
  final TalkerInerceptor _talkerInerceptor;

  late final Dio _dio;

  DioProvider(this._talkerInerceptor) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: DurationConstants.connectTimeout,
        receiveTimeout: DurationConstants.receiveTimeout,
        sendTimeout: DurationConstants.sendTimeout,
        contentType: Headers.jsonContentType,
        headers: {
          'accept': 'application/json, text/plain, */*',
          'User-Agent': 'unknown',
        },
      ),
    )..interceptors.addAll([
        if (appFlavor == 'dev') _talkerInerceptor,
      ]);
  }

  Dio get dio => _dio;
}
