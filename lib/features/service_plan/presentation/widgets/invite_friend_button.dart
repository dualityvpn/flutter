import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/shared/presentation/widgets/text_badge.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class InviteFriendButton extends StatelessWidget {
  const InviteFriendButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.pushNamed(AppRoutes.referral.name),
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: const EdgeInsetsGeometry.symmetric(vertical: 16.0),
        child: TextBadge(title: S.current.dashboardLimitExhaustedInviteButton),
      ),
    );
  }
}
