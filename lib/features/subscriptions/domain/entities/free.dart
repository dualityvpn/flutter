part of 'purchase_entity.dart';

class Free extends PurchaseEntity {
  const Free({
    super.iosProductId = "",
  });

  @override
  String name(BuildContext context, {String? nameFromIap}) => S.of(context).accountSubscriptionSubscriptionTypeFree;
}
