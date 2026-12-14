import 'dart:async';

import 'package:collection/collection.dart';
import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/features/routing/data/models/rule_model.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:duality/features/servers/data/datasources/local/servers_local_datasource.dart';
import 'package:duality/features/servers/data/datasources/remote/servers_remote_datasource.dart';
import 'package:duality/features/servers/data/models/remote_vpn_server.dart';
import 'package:duality/features/servers/domain/entities/remote_vpn_server_entity.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/servers/data/repositories/servers_repository_impl.dart';

abstract interface class ServersRepository {
  Future<Either<Failure, List<RemoteVpnServerEntity>>> list();

  Future<Either<Failure, void>> saveConfigRequest(ConfigRequestEntity configRequestEntity);

  Future<void> delete();

  Future<ConfigRequestEntity?> getConfigRequest();

  Future<RemoteVpnServerEntity?> getServer();

  Future<List<RemoteVpnServerEntity>> servers();
}
