import 'package:dartz/dartz.dart';
import 'package:duality/core/enums/code_refusal.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/usecases/load_profile.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:duality/features/referral/domain/usecases/redeem_code.dart';
import 'package:duality/features/referral/presentation/bloc/enter_code/enter_code_bloc.dart';
import 'package:duality/features/service_plan/domain/usecases/get_limits.dart';
import 'package:duality/features/service_plan/domain/usecases/update_and_get_adapty_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRedeemCodeUseCase extends Mock implements RedeemCodeUseCase {}

class MockLoadProfileUseCase extends Mock implements LoadProfileUseCase {}

class MockGetLimitsUseCase extends Mock implements GetLimitsUseCase {}

class MockUpdateAndGetAdaptyProfileUseCase extends Mock
    implements UpdateAndGetAdaptyProfileUseCase {}

class MockProfileEntity extends Mock implements ProfileEntity {}

class MockLimitsEntity extends Mock implements LimitsEntity {}

void main() {
  group('EnterCodeBloc', () {
    late MockRedeemCodeUseCase redeemCode;
    late MockLoadProfileUseCase loadProfile;
    late MockGetLimitsUseCase getLimits;
    late MockUpdateAndGetAdaptyProfileUseCase updateAdaptyProfile;
    late MockProfileEntity profile;
    late EnterCodeBloc bloc;

    final VoucherRedeemedEntity voucher = VoucherRedeemedEntity(
      accessLevel: AccessLevel.premium,
      accessUntil: DateTime.utc(2027, 3, 12),
    );

    setUpAll(() => registerFallbackValue(MockProfileEntity()));

    setUp(() {
      redeemCode = MockRedeemCodeUseCase();
      loadProfile = MockLoadProfileUseCase();
      getLimits = MockGetLimitsUseCase();
      updateAdaptyProfile = MockUpdateAndGetAdaptyProfileUseCase();
      profile = MockProfileEntity();
      when(() => loadProfile.call(null)).thenAnswer((_) async => profile);
      when(
        () => getLimits.call(null),
      ).thenAnswer((_) async => MockLimitsEntity());
      when(() => updateAdaptyProfile.call(any())).thenAnswer((_) async => null);
      bloc = EnterCodeBloc(
        redeemCode,
        loadProfile,
        getLimits,
        updateAdaptyProfile,
      );
    });

    tearDown(() => bloc.close());

    Future<EnterCodeState> redeemed(String code) async {
      bloc.add(EnterCodeEvent.redeem(code));
      return bloc.stream.firstWhere((state) => !state.isLoading);
    }

    test('sends the code as typed, trimmed of the spaces around it', () async {
      when(
        () => redeemCode.call(any()),
      ).thenAnswer((_) async => Right(voucher));

      await redeemed('  abcd-efgh-ijkm-npqr ');

      verify(() => redeemCode.call('abcd-efgh-ijkm-npqr')).called(1);
    });

    test(
      'a redeemed voucher is shown and the profile and the Adapty profile are read again',
      () async {
        when(
          () => redeemCode.call(any()),
        ).thenAnswer((_) async => Right(voucher));

        final EnterCodeState state = await redeemed('ABCD-EFGH-IJKM-NPQR');
        await untilCalled(() => updateAdaptyProfile.call(any()));

        expect(state.redeemed, voucher);
        expect(state.failure, isNull);
        verify(() => loadProfile.call(null)).called(1);
        verify(() => updateAdaptyProfile.call(profile)).called(1);
        verifyNever(() => getLimits.call(null));
      },
    );

    test(
      'an applied referral code is shown and the traffic limits are read again',
      () async {
        when(
          () => redeemCode.call(any()),
        ).thenAnswer((_) async => const Right(ReferralAppliedEntity()));

        final EnterCodeState state = await redeemed('FRIEND15');
        await untilCalled(() => getLimits.call(null));

        expect(state.redeemed, const ReferralAppliedEntity());
        verify(() => getLimits.call(null)).called(1);
        verifyNever(() => loadProfile.call(null));
      },
    );

    test('a failed refresh keeps the redeemed answer', () async {
      when(
        () => redeemCode.call(any()),
      ).thenAnswer((_) async => Right(voucher));
      when(() => loadProfile.call(null)).thenThrow(const NoInternetFailure());

      final EnterCodeState state = await redeemed('ABCD-EFGH-IJKM-NPQR');

      expect(state.redeemed, voucher);
      expect(state.failure, isNull);
    });

    test('a refusal is shown once and nothing is read again', () async {
      const Failure refusal = CodeRefusedFailure(
        CodeRefusal.activeSubscription,
      );
      when(
        () => redeemCode.call(any()),
      ).thenAnswer((_) async => const Left(refusal));

      final EnterCodeState state = await redeemed('ABCD-EFGH-IJKM-NPQR');

      expect(state.failure, refusal);
      expect(state.showMessage, isTrue);
      expect(state.redeemed, isNull);
      verifyNever(() => loadProfile.call(null));
      verifyNever(() => getLimits.call(null));
    });

    test('a blank code is not sent', () async {
      bloc.add(const EnterCodeEvent.redeem('   '));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isLoading, isFalse);
      verifyNever(() => redeemCode.call(any()));
    });
  });
}
