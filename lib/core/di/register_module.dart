import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:app_links/app_links.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker_flutter/talker_flutter.dart';

@module
abstract class RegisterModule {
  @preResolve
  @singleton
  Future<SharedPreferences> get sharedPreferences => SharedPreferences.getInstance();

  @singleton
  SharedPreferencesAsync get sharedPreferencesAsync => SharedPreferencesAsync();

  @singleton
  FlutterSecureStorage get flutterSecureStorage {
    AndroidOptions getAndroidOptions() => const AndroidOptions(
      encryptedSharedPreferences: true,
    );
    return FlutterSecureStorage(aOptions: getAndroidOptions());
  }

  @singleton
  DeviceInfoPlugin get deviceInfoPlugin => DeviceInfoPlugin();

  @singleton
  Talker get talker => TalkerFlutter.init(
    settings: TalkerSettings(
      timeFormat: TimeFormat.yearMonthDayAndTime,
    ),
  );

  @lazySingleton
  InternetConnection get internetConnection => InternetConnection();

  @singleton
  VPNInteractor vpnInteractor(TunnelPlatform tunnelPlatform) => VPNInteractor(tunnelPlatform);

  @lazySingleton
  GoogleSignIn get signIn => GoogleSignIn.instance;

  @lazySingleton
  Adapty get adapty => Adapty();

  @lazySingleton
  AdaptyUI get adaptyUI => AdaptyUI();

  @singleton
  AppLinks get appLinks => AppLinks();

  @lazySingleton
  InAppReview get inAppReview => InAppReview.instance;
}
