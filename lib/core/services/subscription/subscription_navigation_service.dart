import 'dart:async';

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/magic_link/magic_link_service.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';

/// The one way to a plan from every button that offers one (dashboard, Settings, My account,
/// servers): the in-app subscription screen where the install pays through the app store,
/// the website's checkout, signed in through a magic link, everywhere else
/// ([InstallationService.purchaseChannel]: an APK install, Windows).
@singleton
class SubscriptionNavigationService {
  final InstallationService _installationService;
  final MagicLinkService _magicLinkService;
  final LoggerService _logger;

  SubscriptionNavigationService(
    this._installationService,
    this._magicLinkService,
    this._logger,
  );

  Future<void> navigateToSubscription(BuildContext context) async {
    final PurchaseChannel channel = await _installationService.purchaseChannel();
    _logger.log('Subscription navigation: ${channel.name}');
    if (!context.mounted) return;
    switch (channel) {
      case PurchaseChannel.store:
        context.pushNamed(AppRoutes.subscription.name);
      case PurchaseChannel.webCheckout:
        await _openWebCheckoutShowingProgress(context);
    }
  }

  /// Signs the user in on the website and opens its checkout in the browser. Throws when the
  /// sign-in code cannot be had or the browser cannot be opened.
  Future<void> openWebCheckout() async {
    final String magicToken = await _magicLinkService.generateMagicLink();
    await _magicLinkService.openAuthenticatedWebsite(magicToken);
    _logger.log('The checkout is open in the browser');
  }

  /// A progress indicator while the code is fetched and the browser started, then an error
  /// with a retry when that failed. The plan on the dashboard updates when the window comes
  /// back to the front (ServicePlanBloc reloads on resume).
  Future<void> _openWebCheckoutShowingProgress(BuildContext context) async {
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      ),
    );
    Object? failure;
    try {
      await openWebCheckout();
    } on Object catch (e, s) {
      failure = e;
      _logger.handle(e, stackTrace: s, msg: 'Opening the web checkout failed');
    } finally {
      navigator.pop();
    }
    if (failure == null || !context.mounted) return;
    final bool retry = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(S.current.networkErrorTitle),
            content: const Text('Failed to open payment page. Please try again.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(MaterialLocalizations.of(dialogContext).closeButtonLabel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(S.current.commonRetry),
              ),
            ],
          ),
        ) ??
        false;
    if (retry && context.mounted) await _openWebCheckoutShowingProgress(context);
  }
}
