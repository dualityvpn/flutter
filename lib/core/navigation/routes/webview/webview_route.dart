part of 'package:duality/core/navigation/app_router.dart';

RouteBase get webviewRoute => GoRoute(
  path: AppRoutes.webview.path,
  name: AppRoutes.webview.name,
  builder: (context, state) => WebViewPage(
    params: state.extra as WebViewParams,
  ),
);
