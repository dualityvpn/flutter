import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_config_version.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/service_plan/data/datasources/remote/vpn_remote_datasource_impl.dart';

abstract interface class VpnRemoteDatasource {
  Future<ConfigWithOutbound> config(ConfigRequest configRequest, VpnConfigVersion version);
}
