import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

extension LocaleX on Locale {
  String languageByLocale(BuildContext context) {
    switch (languageCode) {
      case 'en':
        return S.of(context).changeLanguageEnglish;
      case 'es':
        return S.of(context).changeLanguageSpanish;
      case 'fr':
        return S.of(context).changeLanguageFrench;
      case 'de':
        return S.of(context).changeLanguageGerman;
      case 'ja':
        return S.of(context).changeLanguageJapanese;
      case 'ru':
        return S.of(context).changeLanguageRussian;
      case 'ar':
        return S.of(context).changeLanguageArabic;
      case 'hy':
        return S.of(context).changeLanguageArmenian;
      case 'el':
        return S.of(context).changeLanguageGreek;
      case 'hi':
        return S.of(context).changeLanguageHindi;
      case 'id':
        return S.of(context).changeLanguageIndonesian;
      case 'it':
        return S.of(context).changeLanguageItalian;
      case 'kk':
        return S.of(context).changeLanguageKazakh;
      case 'ky':
        return S.of(context).changeLanguageKyrgyz;
      case 'pl':
        return S.of(context).changeLanguagePolish;
      case 'pt':
        return S.of(context).changeLanguagePortuguese;
      case 'ro':
        return S.of(context).changeLanguageRomanian;
      case 'tr':
        return S.of(context).changeLanguageTurkish;
      case 'uk':
        return S.of(context).changeLanguageUkrainian;
      case 'uz':
        return S.of(context).changeLanguageUzbek;
      case 'vi':
        return S.of(context).changeLanguageVietnamese;
      default:
        return S.of(context).changeLanguageEnglish;
    }
  }
}
