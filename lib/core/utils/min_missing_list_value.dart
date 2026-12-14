import 'dart:math';

int findMissingNumber(List<int> values) {
  int? missingValue;
  final valuesSet = values.toSet();
  for (int i in values) {
    if (i > 1 && !valuesSet.contains(i + 1)) {
      if (missingValue == null || i + 1 < missingValue) {
        missingValue = i + 1;
      }
    }
  }
  if (missingValue != null) {
    return missingValue;
  }
  if (values.isEmpty) {
    return 1;
  }
  return values.reduce(max) + 1;
}
