import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/routing/data/models/rule_model.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'package:duality/features/routing/data/datasources/local/routing_local_datasource_impl.dart';

abstract interface class RoutingLocalDatasource {
  Future<void> save(String name);

  Future<AppRoutes> get();

  Future<void> saveRule(RuleModel rule);

  Future<List<RuleModel>> getRules();

  Future<void> deleteRule(int index);

  Future<void> selectRule(RuleModel rule);

  Future<void> changeRule(RuleModel rule);

  AppRoutes get firstPage;
}
