import 'package:duality/core/constants/environment_constants.dart';

/// The page of the site that tells how to set up a router: the site's address and [path]. The
/// one place the app keeps that path.
abstract class RouterSetupGuide {
  static const String path = '/router';

  static String get url => '${EnvironmentConstants.websiteUrl}$path';
}
