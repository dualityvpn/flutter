import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_error_codes.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/features/service_plan/data/datasources/inner/vpn_config_version_inner_datasource.dart';
import 'package:duality/features/service_plan/data/datasources/remote/vpn_remote_datasource.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_config_version.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/service_plan/data/repositories/vpn_repository_impl.dart';

abstract interface class VpnRepository {
  /// The configuration version a connect starts with.
  VpnConfigVersion get configVersion;

  /// Starts the later connects of this app process with [version].
  void rememberConfigVersion(VpnConfigVersion version);

  /// Fetches the [version] configuration. A request that did not get the backend's own answer
  /// fails with [ConfigUnreachableFailure].
  Future<Either<Failure, ConfigWithOutbound>> config(ConfigRequest configRequest, VpnConfigVersion version);
}
