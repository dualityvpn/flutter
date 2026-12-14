import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/routing/data/datasources/local/routing_local_datasource.dart';
import 'package:duality/features/routing/data/datasources/remote/routing_remote_datasource.dart';
import 'package:duality/features/routing/data/models/available_routes_response.dart';
import 'package:duality/features/routing/data/models/rule_model.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/routing/data/repositories/routing_repository_impl.dart';

abstract interface class RoutingRepository {
  Future<AppRoutes> get();

  Future<Either<Failure, void>> save(String name);

  Future<Either<Failure, AvailableRoutesResponse>> availableRoutes();

  Future<Either<Failure, void>> saveRule(RuleEntity rule);

  Future<Either<Failure, void>> changeRule(RuleEntity rule);

  Future<Either<Failure, List<RuleModel>>> getRules();

  Future<Either<Failure, bool>> deleteRule(int index);

  Future<Either<Failure, void>> selectRule(RuleEntity rule);
}
