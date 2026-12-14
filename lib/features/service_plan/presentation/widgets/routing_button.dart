import 'package:duality/core/extensions/context_extension.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/theme/app_styles_theme.dart';
import 'package:duality/core/ui/app_colors.dart';
import 'package:duality/core/ui/assets_catalog.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

class RoutingButton extends StatelessWidget {
  final AppRoutes route;
  const RoutingButton({
    super.key,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    final AppStylesTheme? styles = context.styles;
    final ServicePlanBloc bloc = context.read<ServicePlanBloc>();

    return GestureDetector(
      onTap: () {
        if (route == AppRoutes.routingFirst) {
          bloc.add(const ServicePlanEvent.changeRoutingPage(AppRoutes.routingEmpty));
        }
        context.pushNamed(route.name);
      },
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            SvgPicture.asset(AssetsCatalog.share),
            const SizedBox(width: 8.0),
            Text(
              S.current.routingRoutingTitle,
              style: styles?.titleMedium.copyWith(color: AppColors.white),
            ),
            const Spacer(),
            if (AppRoutes.routingFirst == route) TextBadge(title: S.current.dashboardButtonTitleTryItNow),
            const SizedBox(width: 10.0),
            SvgPicture.asset(AssetsCatalog.circleRightArrow, matchTextDirection: true),
          ],
        ),
      ),
    );
  }
}
