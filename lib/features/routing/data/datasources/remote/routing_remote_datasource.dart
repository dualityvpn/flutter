import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/routing/data/models/available_routes_response.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/routing/data/datasources/remote/routing_remote_datasource_impl.dart';

abstract interface class RoutingRemoteDatasource {
  Future<AvailableRoutesResponse> availableRoutes();
}
