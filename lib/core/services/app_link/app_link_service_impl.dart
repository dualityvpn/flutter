part of 'package:duality/core/services/app_link/app_link_service.dart';

@LazySingleton(as: AppLinkService)
class AppLinkServiceImpl implements AppLinkService {
  final AppLinks _appLinks;
  final LoggerService _logger;

  AppLinkServiceImpl(
    this._appLinks,
    this._logger,
  );

  @override
  AppLinks get appLinks => _appLinks;

  @override
  void uriLinkListener(GoRouter router, {required Uri? uri}) {
    if (uri == null) {
      return;
    }
    _handle(router, uri: uri);
  }

  void _handle(GoRouter router, {required Uri uri}) {
    _logger.log('📱 Deep link received: ${uri.toString()}');

    // Note: Referral deep links are handled by AppsFlyer SDK callbacks
    // This avoids duplicate processing of the same deep link
    // AppsFlyer handles attribution, storage, and immediate application for authenticated users

    // TODO: Add non-referral deep link handling here if needed (e.g., navigate to specific screens)
  }
}
