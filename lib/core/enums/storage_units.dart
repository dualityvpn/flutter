import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

enum StorageUnits {
  mb,
  gb;

  String units(BuildContext context) {
    switch (this) {
      case StorageUnits.gb:
        return S.of(context).commonGB;
      case StorageUnits.mb:
        return S.of(context).commonMB;
    }
  }
}
