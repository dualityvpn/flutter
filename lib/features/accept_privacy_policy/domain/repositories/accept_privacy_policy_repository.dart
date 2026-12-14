import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/features/accept_privacy_policy/data/datasource/remote/accept_privacy_policy_remote_datasource.dart';
import 'package:duality/features/accept_privacy_policy/data/models/accept_privacy_policy_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/accept_privacy_policy/data/repositories/accept_privacy_policy_repository_impl.dart';

abstract interface class AcceptPrivacyPolicyRepository {
  Future<Either<Failure, bool>> acceptPrivacyPolicy();
}
