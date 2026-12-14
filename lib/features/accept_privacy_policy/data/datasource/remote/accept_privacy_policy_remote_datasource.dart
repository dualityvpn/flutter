import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/accept_privacy_policy/data/models/accept_privacy_policy_response.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/accept_privacy_policy/data/datasource/remote/accept_privacy_policy_remote_datasource_impl.dart';

abstract interface class AcceptPrivacyPolicyRemoteDatasource {
  Future<AcceptPrivacyPolicyResponse> acceptPrivacyPolicy();
}
