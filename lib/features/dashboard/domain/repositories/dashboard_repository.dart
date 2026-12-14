import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/features/dashboard/data/datasource/local/dashboard_local_datasource.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/dashboard/data/repositories/dashboard_repository_impl.dart';

abstract interface class DashboardRepository {
  Future<bool> get();

  Future<Either<Failure, void>> save();
}
