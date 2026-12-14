import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/magic_link/magic_link_service.dart';
import 'package:injectable/injectable.dart';
import 'package:url_launcher/url_launcher.dart';

@Singleton(as: MagicLinkService)
class MagicLinkServiceImpl implements MagicLinkService {
  final AuthHttpService _authHttpService;
  final LoggerService _logger;

  MagicLinkServiceImpl(
    this._authHttpService,
    this._logger,
  );

  @override
  Future<String> generateMagicLink() async {
    try {
      _logger.log('Generating magic link token...');

      final response = await _authHttpService.post(
        ApiRoutes.magicLinkGenerate,
      );

      // Parse response following the API structure
      final data = response.data;
      final String magicToken;

      if (data is Map) {
        // Handle wrapped response: { "data": { "magic_token": "..." } }
        if (data['data'] is Map) {
          magicToken = data['data']['magic_token'] as String;
        } else {
          magicToken = data['magic_token'] as String;
        }
      } else {
        throw Exception('Invalid response format');
      }

      _logger.log('Magic link token generated successfully');
      return magicToken;
    } catch (e) {
      _logger.handle(
        e,
        msg: 'Failed to generate magic link',
      );
      rethrow;
    }
  }

  @override
  Future<void> openAuthenticatedWebsite(String magicToken) async {
    try {
      final url = checkoutUrl(EnvironmentConstants.websiteUrl, magicToken);
      _logger.log('Opening the checkout: ${withoutQuery(url)}');

      // Check if URL can be launched
      final bool canLaunch = await canLaunchUrl(url);

      if (!canLaunch) {
        throw Exception('Cannot launch ${withoutQuery(url)}');
      }

      // Open in external browser
      final bool launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception('Failed to launch ${withoutQuery(url)}');
      }

      _logger.log('Successfully opened authenticated website');
    } catch (e) {
      _logger.handle(
        e,
        msg: 'Failed to open authenticated website',
      );
      rethrow;
    }
  }

  /// The page of the site that signs the user in with [magicToken] and then shows the plans
  /// (`/auth/verify` of the site goes on to `/profile/plans`).
  static Uri checkoutUrl(String base, String magicToken) => Uri.parse(
    '${base.endsWith('/') ? base.substring(0, base.length - 1) : base}/auth/verify',
  ).replace(queryParameters: {'code': magicToken});

  /// [url] without its query, for logs: the query holds the one-time sign-in code.
  static String withoutQuery(Uri url) => '${url.scheme}://${url.host}${url.path}';
}
