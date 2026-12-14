import 'package:dio/dio.dart';
import 'package:duality/core/services/crash_reporting/no_crash_reporter.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/enums/code_refusal.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/referral/data/datasources/remote/referral_remote_datasource.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:duality/features/referral/domain/repositories/code_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker_flutter/talker_flutter.dart';

class MockAuthHttpService extends Mock implements AuthHttpService {}

class MockTalker extends Mock implements Talker {}

void main() {
  group('CodeRepositoryImpl with ReferralRemoteDatasourceImpl', () {
    late MockAuthHttpService http;
    late CodeRepositoryImpl repository;

    setUp(() {
      http = MockAuthHttpService();
      repository = CodeRepositoryImpl(
        ReferralRemoteDatasourceImpl(http),
        ExceptionToFailureConverter(MockTalker(), const NoCrashReporter()),
      );
    });

    void answer(Map<String, dynamic> body) =>
        when(
          () => http.post<dynamic>(
            ApiRoutes.codeRedeem,
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => Response(
            data: body,
            statusCode: 200,
            requestOptions: RequestOptions(),
          ),
        );

    void refuse(Exception exception) => when(
      () => http.post<dynamic>(ApiRoutes.codeRedeem, data: any(named: 'data')),
    ).thenThrow(exception);

    test('posts the code as typed to /v1/code/redeem', () async {
      answer({
        'data': {
          'redeemed': {
            'kind': 'referral',
            'success': true,
            'referrer_package_id': 'a',
            'referred_package_id': 'b',
          },
        },
      });

      await repository.redeem('friend15');

      verify(
        () => http.post<dynamic>(
          ApiRoutes.codeRedeem,
          data: {'code': 'friend15'},
        ),
      ).called(1);
    });

    test('a voucher answer gives its access level and date', () async {
      answer({
        'data': {
          'redeemed': {
            'kind': 'voucher',
            'product_id': 'premium_monthly',
            'access_level': 'premium',
            'period_months': 1,
            'access_until': '2027-03-12T10:00:00Z',
          },
        },
      });

      final result = await repository.redeem('ABCD-EFGH-IJKM-NPQR');

      expect(
        result.getOrElse(() => throw StateError('refused')),
        VoucherRedeemedEntity(
          accessLevel: AccessLevel.premium,
          accessUntil: DateTime.utc(2027, 3, 12, 10),
        ),
      );
    });

    test('a referral answer is an applied referral code', () async {
      answer({
        'data': {
          'redeemed': {
            'kind': 'referral',
            'success': true,
            'referrer_package_id': 'referral_15gb',
            'referred_package_id': 'referral_15gb',
            'referrer_id': null,
          },
        },
      });

      final result = await repository.redeem('FRIEND15');

      expect(
        result.getOrElse(() => throw StateError('refused')),
        const ReferralAppliedEntity(),
      );
    });

    test(
      '15008 is the refusal of an account with an active subscription',
      () async {
        refuse(
          ApiException(
            'The account already has an active subscription',
            code: 15008,
            title: 'VoucherAccountSubscribed',
          ),
        );

        final result = await repository.redeem('ABCD-EFGH-IJKM-NPQR');

        expect(
          result.swap().getOrElse(() => throw StateError('redeemed')),
          const CodeRefusedFailure(CodeRefusal.activeSubscription),
        );
      },
    );

    test('429 is too many attempts', () async {
      refuse(TooManyRequestsHttpException());

      final result = await repository.redeem('ABCD-EFGH-IJKM-NPQR');

      expect(
        result.swap().getOrElse(() => throw StateError('redeemed')),
        const TooManyAttemptsFailure(),
      );
    });

    test('another API error keeps its message', () async {
      refuse(
        ApiException('Adapty is unavailable', code: 503, title: 'AdaptyError'),
      );

      final result = await repository.redeem('ABCD-EFGH-IJKM-NPQR');

      expect(
        result.swap().getOrElse(() => throw StateError('redeemed')),
        const MessageFailure('Adapty is unavailable'),
      );
    });
  });

  group('CodeRefusal.fromApiCode', () {
    test('maps every voucher and referral refusal the field can get', () {
      expect(
        {
          for (final code in [
            15001,
            15002,
            15004,
            15008,
            13201,
            13202,
            13203,
            13204,
            13205,
            13206,
            13301,
          ])
            code: CodeRefusal.fromApiCode(code),
        },
        {
          15001: CodeRefusal.notFound,
          15002: CodeRefusal.alreadyRedeemed,
          15004: CodeRefusal.unavailable,
          15008: CodeRefusal.activeSubscription,
          13201: CodeRefusal.notFound,
          13202: CodeRefusal.notFound,
          13203: CodeRefusal.ownCode,
          13204: CodeRefusal.expired,
          13205: CodeRefusal.alreadyUsed,
          13206: CodeRefusal.alreadyUsed,
          13301: CodeRefusal.unlimitedTraffic,
        },
      );
    });

    test('other codes are not code refusals', () {
      expect(CodeRefusal.fromApiCode(12080), isNull);
      expect(CodeRefusal.fromApiCode(500), isNull);
    });
  });
}
