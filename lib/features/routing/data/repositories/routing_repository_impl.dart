part of 'package:duality/features/routing/domain/repositories/routing_repository.dart';

@LazySingleton(as: RoutingRepository)
class RoutingRepositoryImpl implements RoutingRepository {
  final RoutingLocalDatasource _routingLocalDatasource;
  final RoutingRemoteDatasource _routingRemoteDatasource;
  final ExceptionToFailureConverter _converter;
  final ServersInnerDatasource _serversInnerDatasource;

  RoutingRepositoryImpl(
    this._routingLocalDatasource,
    this._converter,
    this._routingRemoteDatasource,
    this._serversInnerDatasource,
  );

  List<RuleModel> _rules = <RuleModel>[];
  bool initialized = false;

  @override
  Future<AppRoutes> get() async => await _routingLocalDatasource.get();

  @override
  Future<Either<Failure, void>> save(String name) async {
    try {
      await _routingLocalDatasource.save(name);
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, AvailableRoutesResponse>> availableRoutes() async {
    try {
      final AvailableRoutesResponse availableRoutesResponse = await _routingRemoteDatasource.availableRoutes();
      return Right(availableRoutesResponse);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, List<RuleModel>>> getRules() async {
    try {
      if (!initialized) {
        final List<RuleModel> rules = await _routingLocalDatasource.getRules();
        _rules = rules;
        initialized = true;
        return Right(rules);
      } else {
        return Right(_rules);
      }
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> saveRule(RuleEntity rule) async {
    try {
      final AppRoutes routingPage = _routingLocalDatasource.firstPage;
      await _routingLocalDatasource.saveRule(rule.toRuleModel());
      _rules.add(rule.toRuleModel());
      final AppRoutes newRoutingPage = _routingLocalDatasource.firstPage;
      if (routingPage != newRoutingPage) {
        await save(AppRoutes.rules.name);
        _serversInnerDatasource.serversStream.add(const ServicePlanEvent.changeRoutingPage(AppRoutes.rules));
      }
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, bool>> deleteRule(int index) async {
    try {
      bool shouldSelectServer = false;
      final AppRoutes routingPage = _routingLocalDatasource.firstPage;
      await _routingLocalDatasource.deleteRule(index);
      _rules.removeWhere((rule) {
        if (rule.index == index && rule.isSelected) {
          shouldSelectServer = true;
        }
        return rule.index == index;
      });
      final AppRoutes newRoutingPage = _routingLocalDatasource.firstPage;
      if (routingPage != newRoutingPage) {
        await save(AppRoutes.routingEmpty.name);
        _serversInnerDatasource.serversStream.add(const ServicePlanEvent.changeRoutingPage(AppRoutes.routingEmpty));
      }
      return Right(shouldSelectServer);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> selectRule(RuleEntity rule) async {
    try {
      await _routingLocalDatasource.selectRule(rule.toRuleModel());
      final RuleModel selectedRule = rule.toRuleModel();
      _rules = _rules.map((r) {
        if (r == selectedRule) {
          return r.copyWith(!r.isSelected);
        }
        if (r.isSelected) {
          return r.copyWith(false);
        }

        return r;
      }).toList();
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> changeRule(RuleEntity rule) async {
    try {
      await _routingLocalDatasource.changeRule(rule.toRuleModel());
      final RuleModel selectedRule = rule.toRuleModel();
      _rules = _rules.map((r) {
        if (r.index == selectedRule.index) {
          return selectedRule;
        }

        return r;
      }).toList();
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }
}
