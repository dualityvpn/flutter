import 'package:duality/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

abstract class DateFormatter {
  /// The date in the app's language (`Intl.defaultLocale`, which `S.load` sets),
  /// with Western digits in every language, as the strings have them (Arabic
  /// would otherwise get Arabic-Indic digits).
  static String format(DateTime date) => (DateFormat.yMMMd()..useNativeDigits = false).format(date);

  static String? inDaysOrHours(
    BuildContext context, {
    required DateTime date,
  }) {
    final DateTime now = DateTime.now();
    if (now.isAfter(date)) {
      return null;
    }
    final Duration durationDiffer = date.difference(now);
    final int inDays = durationDiffer.inDays;
    if (inDays > 0) {
      return S.of(context).dashboardTrafficNextResetInDays(inDays);
    }
    final inHours = durationDiffer.inHours;
    if (inHours > 0) {
      return S.of(context).dashboardTrafficNextResetInHours(inHours);
    }
    return null;
  }
}
