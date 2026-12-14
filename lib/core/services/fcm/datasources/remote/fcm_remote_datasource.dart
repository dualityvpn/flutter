import 'dart:io';

import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/device_info/device_info.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/auth/data/models/device_type.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/fcm/datasources/remote/fcm_remote_datasource_impl.dart';

abstract class FcmRemoteDatasource {
  Future<Response<dynamic>> sendFirebaseToken({required String token});

  Future<Response<dynamic>> deleteFirebaseToken({required String token});
}
