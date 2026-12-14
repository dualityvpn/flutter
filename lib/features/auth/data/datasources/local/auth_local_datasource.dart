import 'dart:convert';

import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:duality/core/exceptions/secure_storage_exception.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/auth/data/datasources/local/auth_local_datasource_impl.dart';

abstract interface class AuthLocalDatasource {
  Future<void> saveTokenModel(TokenModel tokenModel);

  Future<TokenModel> getTokenModel();

  Future<void> deleteTokenModel();
}
