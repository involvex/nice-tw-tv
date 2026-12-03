import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/core/network/webview_url_policy.dart';
import 'package:nice_tv/core/storage/app_storage.dart';
import 'package:nice_tv/features/auth/data/auth_repository.dart';

void main() {
  group('WebViewUrlPolicy', () {
    test('allows Twitch HTTPS hosts by suffix', () {
      expect(
        WebViewUrlPolicy.isLoginNavigationAllowed(
          'https://id.twitch.tv/oauth2/authorize',
        ),
        isTrue,
      );
      expect(
        WebViewUrlPolicy.isEmbedNavigationAllowed(
          'https://player.twitch.tv/?channel=x',
        ),
        isTrue,
      );
      expect(
        WebViewUrlPolicy.isEmbedNavigationAllowed(
          'https://usher.ttvnw.net/api/channel/hls/x.m3u8',
        ),
        isTrue,
      );
    });

    test('rejects substring spoof and dangerous schemes', () {
      expect(
        WebViewUrlPolicy.isEmbedNavigationAllowed(
          'https://evil.example/?x=.twitch.tv/',
        ),
        isFalse,
      );
      expect(
        WebViewUrlPolicy.isEmbedNavigationAllowed('javascript:alert(1)'),
        isFalse,
      );
      expect(
        WebViewUrlPolicy.isEmbedNavigationAllowed('file:///sdcard/x.html'),
        isFalse,
      );
      expect(
        WebViewUrlPolicy.isLoginNavigationAllowed(
          'https://doubleclick.net/ads',
        ),
        isFalse,
      );
    });

    test('redacts access_token in logs', () {
      final redacted = WebViewUrlPolicy.redactForLog(
        'https://twitch.tv/login#access_token=sekrit&state=abc',
      );
      expect(redacted, contains('access_token=REDACTED'));
      expect(redacted, isNot(contains('sekrit')));
    });
  });

  group('OAuth state', () {
    setUp(() {
      dotenv.loadFromString(
        envString:
            'CLIENT_ID=test_client\nTOKEN_PROXY_URL=https://example.com\n',
      );
    });

    test('extractTokenFromRedirect requires matching state', () {
      final repo = AuthRepository(dio: Dio(), tokenStorage: TokenStorage());
      final authorize = Uri.parse(repo.buildAuthorizeUrl());
      final state = authorize.queryParameters['state']!;
      expect(state, isNotEmpty);

      expect(
        repo.extractTokenFromRedirect(
          'https://twitch.tv/login#access_token=tok&state=wrong',
        ),
        isNull,
      );
      expect(
        repo.extractTokenFromRedirect(
          'https://twitch.tv/login#access_token=tok&state=$state',
        ),
        'tok',
      );
    });
  });
}
