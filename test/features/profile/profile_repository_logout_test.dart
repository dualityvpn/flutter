import 'package:duality/core/services/crash_reporting/no_crash_reporter.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';
import 'package:duality/features/profile/data/datasources/remote/profile_remote_datasource.dart';
import 'package:duality/features/profile/domain/repositories/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker_flutter/talker_flutter.dart';

class MockProfileRemoteDatasource extends Mock implements ProfileRemoteDatasource {}

class MockTalker extends Mock implements Talker {}

class MockAuthLocalDatasource extends Mock implements AuthLocalDatasource {}

class MockAppUser extends Mock implements AppUser {}

class MockSharedPreferencesAsync extends Mock implements SharedPreferencesAsync {}

class MockVPNInteractor extends Mock implements VPNInteractor {}

void main() {
  group('ProfileRepositoryImpl logout', () {
    late MockProfileRemoteDatasource mockRemoteDatasource;
    late MockVPNInteractor mockVpnInteractor;
    late ProfileRepositoryImpl repository;

    setUp(() {
      final mockAuthLocalDatasource = MockAuthLocalDatasource();
      final mockSharedPreferences = MockSharedPreferencesAsync();
      mockRemoteDatasource = MockProfileRemoteDatasource();
      mockVpnInteractor = MockVPNInteractor();

      when(() => mockAuthLocalDatasource.deleteTokenModel()).thenAnswer((_) async {});
      when(() => mockSharedPreferences.clear()).thenAnswer((_) async {});
      when(() => mockVpnInteractor.clearLastConfig()).thenAnswer((_) async {});

      repository = ProfileRepositoryImpl(
        mockRemoteDatasource,
        ExceptionToFailureConverter(MockTalker(), const NoCrashReporter()),
        mockAuthLocalDatasource,
        AppInnerDatasource(),
        MockAppUser(),
        mockSharedPreferences,
        mockVpnInteractor,
      );
    });

    test('clears the last VPN config', () async {
      when(() => mockRemoteDatasource.logout()).thenAnswer((_) async {});

      await repository.logout();

      verify(() => mockVpnInteractor.clearLastConfig()).called(1);
    });

    test('clears the last VPN config when the logout request fails', () async {
      when(() => mockRemoteDatasource.logout()).thenThrow(ConnectionErrorException());

      await repository.logout();

      verify(() => mockVpnInteractor.clearLastConfig()).called(1);
    });
  });
}
