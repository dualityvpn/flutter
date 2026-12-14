extension NumX on num {
  static const String kNoInfoSymbol = '–';
  String format({int decimalDigits = 1}) {
    if (this is int) {
      return this == 0 ? kNoInfoSymbol : toString();
    } else {
      return this > 0 ? toDouble().toStringAsFixed(decimalDigits) : "$kNoInfoSymbol$kNoInfoSymbol.$kNoInfoSymbol";
    }
  }
}
