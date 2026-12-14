import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/features/referral/data/datasources/remote/referral_remote_datasource.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/referral/data/repositories/code_repository_impl.dart';

abstract interface class CodeRepository {
  /// Redeems [code] as typed: a voucher key, a referral or a promo code.
  Future<Either<Failure, RedeemedCodeEntity>> redeem(String code);
}
