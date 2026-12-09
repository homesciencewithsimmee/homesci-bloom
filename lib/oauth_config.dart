/// Syntax check only; Google Cloud configuration must be verified separately.
bool hasGoogleOAuthClientId(String value) =>
    RegExp(r'^[0-9]+-[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$')
        .hasMatch(value);

class GoogleOAuthNotConfigured implements Exception {
  const GoogleOAuthNotConfigured();
}
