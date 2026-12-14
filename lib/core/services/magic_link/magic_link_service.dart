abstract interface class MagicLinkService {
  /// Generate a magic link token for authentication
  /// Returns the magic token that should be used in the URL
  /// Throws an exception if the user is not authenticated or request fails
  Future<String> generateMagicLink();

  /// Open the website with authentication using the magic token
  /// The URL will redirect to the /profile page after successful authentication
  Future<void> openAuthenticatedWebsite(String magicToken);
}
