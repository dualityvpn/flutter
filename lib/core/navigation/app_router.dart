import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/accept_privacy_policy/presentation/pages/accept_vpn_privacy_policy_injector.dart';
import 'package:duality/features/application/presentation/pages/init_page.dart';
import 'package:duality/features/auth/presentation/pages/email_registration_injector.dart';
import 'package:duality/features/auth/presentation/pages/reset_password_injector.dart';
import 'package:duality/features/auth/presentation/pages/welcome_back_injector.dart';
import 'package:duality/features/auth/presentation/pages/welcome_injector.dart';
import 'package:duality/features/change_email/presentation/pages/change_email_injector.dart';
import 'package:duality/features/change_password/presentation/pages/change_password_injector.dart';
import 'package:duality/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:duality/features/language/presentation/pages/language_injector.dart';
import 'package:duality/features/network/presentation/pages/network_injector.dart';
import 'package:duality/features/notifications/presentation/pages/notifications_injector.dart';
import 'package:duality/features/profile/presentation/pages/profile_injector.dart';
import 'package:duality/features/referral/presentation/pages/enter_code_injector.dart';
import 'package:duality/features/referral/presentation/pages/referral_page.dart';
import 'package:duality/features/router_setup/domain/router_setup_guide.dart';
import 'package:duality/features/router_setup/presentation/pages/router_setup_page.dart';
import 'package:duality/features/routing/domain/entities/rule_entity.dart';
import 'package:duality/features/routing/presentation/pages/create_rule_injector.dart';
import 'package:duality/features/routing/presentation/pages/empty_routing_page.dart';
import 'package:duality/features/routing/presentation/pages/first_routing_page.dart';
import 'package:duality/features/routing/presentation/pages/routing_injector.dart';
import 'package:duality/features/routing/presentation/pages/rules_injector.dart';
import 'package:duality/features/servers/presentation/pages/servers_injector.dart';
import 'package:duality/features/service_plan/presentation/pages/service_plan_injector.dart';
import 'package:duality/features/settings/presentation/pages/settings_injector.dart';
import 'package:duality/features/shared/domain/entities/web_view_params.dart';
import 'package:duality/features/shared/presentation/pages/web_view_page.dart';
import 'package:duality/features/subscriptions/presentation/pages/subscriptions_injector.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/navigation/routes/accept_vpn_privacy_policy/accept_vpn_privacy_policy_route.dart';
part 'package:duality/core/navigation/routes/auth/auth_route.dart';
part 'package:duality/core/navigation/routes/auth/init_route.dart';
part 'package:duality/core/navigation/routes/auth/login_by_email_route.dart';
part 'package:duality/core/navigation/routes/auth/registration_by_email_route.dart';
part 'package:duality/core/navigation/routes/auth/reset_password_route.dart';
part 'package:duality/core/navigation/routes/auth/welcome_route.dart';
part 'package:duality/core/navigation/routes/change_email/change_email_route.dart';
part 'package:duality/core/navigation/routes/change_password/change_password_route.dart';
part 'package:duality/core/navigation/routes/dashboard/dashboard_route.dart';
part 'package:duality/core/navigation/routes/enter_code/enter_code_route.dart';
part 'package:duality/core/navigation/routes/language/language_route.dart';
part 'package:duality/core/navigation/routes/main/main_route.dart';
part 'package:duality/core/navigation/routes/network/network_route.dart';
part 'package:duality/core/navigation/routes/notifications/notifications_route.dart';
part 'package:duality/core/navigation/routes/profile/profile_route.dart';
part 'package:duality/core/navigation/routes/referral/referral_route.dart';
part 'package:duality/core/navigation/routes/router_setup/router_setup_route.dart';
part 'package:duality/core/navigation/routes/routing/create_rule_route.dart';
part 'package:duality/core/navigation/routes/routing/routing_empty_route.dart';
part 'package:duality/core/navigation/routes/routing/routing_first_route.dart';
part 'package:duality/core/navigation/routes/routing/routing_main_route.dart';
part 'package:duality/core/navigation/routes/routing/rules_route.dart';
part 'package:duality/core/navigation/routes/servers/servers_route.dart';
part 'package:duality/core/navigation/routes/service_plan/service_plan_route.dart';
part 'package:duality/core/navigation/routes/settings/settings_route.dart';
part 'package:duality/core/navigation/routes/subscriptions/subscriptions_route.dart';
part 'package:duality/core/navigation/routes/webview/webview_route.dart';

@lazySingleton
class AppRouter {
  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.init.path,
    redirect: (context, state) {
      final location = state.uri.toString();
      // Guard: if platform provides an external URL (e.g., http/https OneLink),
      // route to a safe internal screen instead of throwing "no routes for location"
      if (location.startsWith('http://') || location.startsWith('https://')) {
        // For deeplinks, let them be handled by the app link service
        // The app link service will navigate to appropriate route
        return AppRoutes.init.path;
      }
      return null;
    },
    routes: [
      initRoute,
      authRoute,
      mainRoute,
      webviewRoute,
    ],
  );
}
