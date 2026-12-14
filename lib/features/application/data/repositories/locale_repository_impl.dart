import 'dart:ui';
import 'package:duality/features/application/domain/repositories/locale_repository.dart';
import 'package:duality/generated/l10n.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@Injectable(as: LocaleRepository)
class LocaleRepositoryImpl implements LocaleRepository {
  static const String _localeKey = 'app_locale';
  final SharedPreferences _prefs;

  const LocaleRepositoryImpl(this._prefs);

  @override
  Future<Locale?> getSavedLocale() async {
    final String? languageCode = _prefs.getString(_localeKey);
    if (languageCode == null) {
      return null;
    }
    return Locale(languageCode);
  }

  @override
  Future<void> saveLocale(Locale locale) async {
    await _prefs.setString(_localeKey, locale.languageCode);
  }

  @override
  Locale getSystemLocale() {
    final Locale systemLocale = PlatformDispatcher.instance.locale;
    // The languages of lib/l10n, the same set the delegate supports
    final bool isSupported = S.delegate.supportedLocales
        .any((Locale supported) => supported.languageCode == systemLocale.languageCode);

    if (isSupported) {
      return Locale(systemLocale.languageCode);
    }
    
    // Default to English
    return const Locale('en');
  }
}
