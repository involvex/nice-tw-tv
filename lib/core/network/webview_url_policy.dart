/// Host suffix allowlists and safe logging for Twitch WebViews.
class WebViewUrlPolicy {
  WebViewUrlPolicy._();

  static const loginHosts = <String>[
    'twitch.tv',
    'twitchcdn.net',
    'ttvnw.net',
    'jtvnw.net',
  ];

  /// Embed player needs Twitch media hosts; tracker/ad hosts are not allowlisted.
  static const embedHosts = <String>[
    'twitch.tv',
    'twitchcdn.net',
    'ttvnw.net',
    'jtvnw.net',
  ];

  static bool isAllowedScheme(String scheme) {
    return scheme == 'https' ||
        scheme == 'about' ||
        scheme == 'data' ||
        scheme == 'blob';
  }

  /// True when [host] is exactly [suffix] or a subdomain of it.
  static bool hostMatchesSuffix(String host, String suffix) {
    final h = host.toLowerCase();
    final s = suffix.toLowerCase();
    return h == s || h.endsWith('.$s');
  }

  static bool hostAllowed(String host, List<String> suffixes) {
    return suffixes.any((s) => hostMatchesSuffix(host, s));
  }

  /// Navigation policy for the OAuth login WebView.
  static bool isLoginNavigationAllowed(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'about' || scheme == 'data' || scheme == 'blob') return true;
    if (scheme != 'https') return false;
    final host = uri.host;
    if (host.isEmpty) return false;
    return hostAllowed(host, loginHosts);
  }

  /// Navigation policy for the Twitch embed player WebView.
  static bool isEmbedNavigationAllowed(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'about' || scheme == 'data' || scheme == 'blob') return true;
    if (scheme != 'https') return false;
    final host = uri.host;
    if (host.isEmpty) return false;
    return hostAllowed(host, embedHosts);
  }

  /// Redacts OAuth tokens from URLs before logging.
  static String redactForLog(String url) {
    return url.replaceAllMapped(
      RegExp(r'(access_token=)([^&#]+)', caseSensitive: false),
      (m) => '${m[1]}REDACTED',
    );
  }
}
