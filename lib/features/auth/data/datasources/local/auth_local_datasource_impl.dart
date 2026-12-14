part of 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';

@LazySingleton(as: AuthLocalDatasource)
class AuthLocalDatasourceImpl implements AuthLocalDatasource {
  final FlutterSecureStorage _flutterSecureStorage;

  AuthLocalDatasourceImpl(this._flutterSecureStorage);

  @override
  Future<void> saveTokenModel(TokenModel tokenModel) async => await _flutterSecureStorage.write(
    key: LocalStorageKeys.tokenModel,
    value: jsonEncode(tokenModel.toJson()),
  );

  @override
  Future<void> deleteTokenModel() async => await _flutterSecureStorage.delete(key: LocalStorageKeys.tokenModel);

  @override
  Future<TokenModel> getTokenModel() async {
    final String? json = await _flutterSecureStorage.read(key: LocalStorageKeys.tokenModel);
    if (json == null) {
      throw EmptySecureStorageValue();
    }
    return TokenModel.fromJson(jsonDecode(json));
  }
}
