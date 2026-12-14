import 'package:app_links/app_links.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/app_link/app_link_service_impl.dart';

abstract interface class AppLinkService {
  AppLinks get appLinks;

  void uriLinkListener(GoRouter router, {required Uri? uri});
}
