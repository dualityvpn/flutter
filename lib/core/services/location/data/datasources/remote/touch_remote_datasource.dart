import 'dart:io';

import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/core/services/location/data/models/touch_info_response.dart';
import 'package:duality/core/services/location/data/models/touch_request.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/location/data/datasources/remote/touch_remote_datasource_impl.dart';

abstract interface class TouchRemoteDatasource {
  Future<TouchInfoResponse> getTouchInfo({String? configId});
}
