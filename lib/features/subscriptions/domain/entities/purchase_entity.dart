import 'package:duality/generated/l10n.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

part 'package:duality/features/subscriptions/domain/entities/free.dart';

abstract interface class PurchaseEntity extends Equatable {
  final String iosProductId;

  const PurchaseEntity({
    required this.iosProductId,
  });

  static const int mbInGb = 1024;

  @override
  List<Object?> get props => [
    iosProductId,
  ];

  String name(
    BuildContext context, {
    String? nameFromIap,
  });
}
