import 'package:duality/core/ui/assets_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class BurgerButton extends StatelessWidget {
  const BurgerButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => Scaffold.of(context).openDrawer(),
      child: SizedBox(
        width: 57.0,
        height: 40.0,
        child: Center(
          child: SvgPicture.asset(AssetsCatalog.burgerIcon),
        ),
      ),
    );
  }
}
