part of 'package:duality/features/routing/data/datasources/local/routing_local_datasource.dart';

@LazySingleton(as: RoutingLocalDatasource)
class RoutingLocalDatasourceImpl implements RoutingLocalDatasource {
  final SharedPreferencesAsync _sharedPreferences;

  RoutingLocalDatasourceImpl(this._sharedPreferences);

  @override
  AppRoutes firstPage = AppRoutes.routingFirst;

  @override
  Future<AppRoutes> get() async {
    final String pageName =
        (await _sharedPreferences.getString(LocalStorageKeys.routingPage)) ?? AppRoutes.routingEmpty.name;
    return AppRoutes.values.firstWhereOrNull((route) => route.name == pageName) ?? AppRoutes.routingEmpty;
  }

  @override
  Future<void> save(String name) async => await _sharedPreferences.setString(LocalStorageKeys.routingPage, name);

  @override
  Future<List<RuleModel>> getRules() async {
    final List<String> jsonRules = (await _sharedPreferences.getStringList(LocalStorageKeys.rules)) ?? [];
    if (jsonRules.isNotEmpty) {
      firstPage = AppRoutes.rules;
    }
    return jsonRules.map((json) => RuleModel.fromJson(jsonDecode(json))).toList();
  }

  @override
  Future<void> saveRule(RuleModel rule) async {
    final List<String> jsonRules = (await _sharedPreferences.getStringList(LocalStorageKeys.rules)) ?? [];
    jsonRules.add(jsonEncode(rule.toJson()));
    if (firstPage != AppRoutes.rules) {
      firstPage = AppRoutes.rules;
    }
    await _sharedPreferences.setStringList(LocalStorageKeys.rules, jsonRules);
  }

  @override
  Future<void> deleteRule(int index) async {
    final List<String> jsonRules = (await _sharedPreferences.getStringList(LocalStorageKeys.rules)) ?? [];
    final List<RuleModel> rules = jsonRules.map((json) => RuleModel.fromJson(jsonDecode(json))).toList();
    final List<String> newJsonRules = rules
        .where((rule) => rule.index != index)
        .map((rule) => jsonEncode(rule.toJson()))
        .toList();
    if (newJsonRules.isEmpty) {
      firstPage = AppRoutes.routingEmpty;
    }
    await _sharedPreferences.setStringList(LocalStorageKeys.rules, newJsonRules);
  }

  @override
  Future<void> selectRule(RuleModel rule) async {
    final List<String> jsonRules = (await _sharedPreferences.getStringList(LocalStorageKeys.rules)) ?? [];
    final List<String> newJsonRules = jsonRules
        .map((json) => RuleModel.fromJson(jsonDecode(json)))
        .map((r) {
          if (r == rule) {
            return rule.copyWith(!r.isSelected);
          }
          if (r.isSelected) {
            return r.copyWith(!r.isSelected);
          }
          return r;
        })
        .map((r) => jsonEncode(r.toJson()))
        .toList();
    await _sharedPreferences.setStringList(LocalStorageKeys.rules, newJsonRules);
  }

  @override
  Future<void> changeRule(RuleModel rule) async {
    final List<String> jsonRules = (await _sharedPreferences.getStringList(LocalStorageKeys.rules)) ?? [];
    final List<String> newJsonRules = jsonRules
        .map((json) => RuleModel.fromJson(jsonDecode(json)))
        .map((r) {
          if (r.index == rule.index) {
            return rule;
          }

          return r;
        })
        .map((r) => jsonEncode(r.toJson()))
        .toList();
    await _sharedPreferences.setStringList(LocalStorageKeys.rules, newJsonRules);
  }
}
