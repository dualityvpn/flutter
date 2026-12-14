part of 'package:duality/features/dashboard/domain/repositories/dashboard_repository.dart';

@LazySingleton(as: DashboardRepository)
class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardLocalDatasource _dashboardLocalDatasource;
  final ExceptionToFailureConverter _converter;

  DashboardRepositoryImpl(
    this._dashboardLocalDatasource,
    this._converter,
  );

  @override
  Future<bool> get() async => await _dashboardLocalDatasource.get();

  @override
  Future<Either<Failure, void>> save() async {
    try {
      await _dashboardLocalDatasource.save();
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }
}
