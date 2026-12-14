import 'package:dartz/dartz.dart';
import 'package:duality/core/constants/api_error_codes.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/features/service_plan/data/datasources/remote/vpn_remote_datasource.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/service_plan/data/repositories/vpn_repository_impl.dart';

abstract interface class VpnRepository {
  Future<Either<Failure, ConfigWithOutbound>> config(ConfigRequest configRequest);
}
