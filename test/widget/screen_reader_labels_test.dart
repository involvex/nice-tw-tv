import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/chat/data/badge_catalog.dart';
import 'package:nice_tv/features/chat/data/irc_message.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';
import 'package:nice_tv/features/emotes/data/emote.dart';
import 'package:nice_tv/features/home/data/twitch_clip.dart';
import 'package:nice_tv/features/home/data/twitch_stream.dart';
import 'package:nice_tv/features/home/presentation/home_screen.dart';
import 'package:nice_tv/features/watch/presentation/watch_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('chat message semantics', () {
    test('includes author, body, and reply target', () {
      final message = ChatMessage(
        id: 'm1',
        channel: 'chan',
        login: 'viewer',
        displayName: 'Viewer',
        message: 'Hello world',
        color: '#FF0000',
        isAction: false,
        timestamp: DateTime.utc(2026, 12, 3),
        replyParent: const ChatReplyParent(
          messageId: 'p1',
          userLogin: 'host',
          displayName: 'Host',
          body: 'orig',
        ),
      );

      expect(
        chatMessageSemanticsLabel(message, mentionHighlight: true),
        'Replying to Host. Viewer: Hello world. Mentions you',
      );
    });

    testWidgets('ChatMessageTile exposes one semantics label', (tester) async {
      final message = ChatMessage(
        id: 'm1',
        channel: 'chan',
        login: 'viewer',
        displayName: 'Viewer',
        message: 'Hello world',
        color: '#FF0000',
        isAction: false,
        timestamp: DateTime.utc(2026, 12, 3),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatMessageTile(
              message: message,
              catalog: EmoteCatalog(),
              badges: BadgeCatalog(),
              fontSize: 14,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Viewer: Hello world'), findsOneWidget);
    });

    testWidgets('ChatMessageTile exposes a Copy message custom action', (
      tester,
    ) async {
      final message = ChatMessage(
        id: 'm1',
        channel: 'chan',
        login: 'viewer',
        displayName: 'Viewer',
        message: 'Hello world',
        color: '#FF0000',
        isAction: false,
        timestamp: DateTime.utc(2026, 12, 3),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatMessageTile(
              message: message,
              catalog: EmoteCatalog(),
              badges: BadgeCatalog(),
              fontSize: 14,
            ),
          ),
        ),
      );

      final semantics = tester.getSemantics(
        find.bySemanticsLabel('Viewer: Hello world'),
      );
      expect(semantics.getSemanticsData().customSemanticsActionIds, isNotEmpty);
    });
  });

  group('watch mute control semantics', () {
    testWidgets('Mute and Unmute labels follow muted state', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: WatchMuteButton(muted: false, onPressed: _noop)),
        ),
      );
      expect(find.byTooltip('Mute'), findsOneWidget);
      expect(find.bySemanticsLabel('Mute'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: WatchMuteButton(muted: true, onPressed: _noop)),
        ),
      );
      expect(find.byTooltip('Unmute'), findsOneWidget);
      expect(find.bySemanticsLabel('Unmute'), findsOneWidget);
    });
  });

  group('home stream card semantics', () {
    test('builds a single channel/title/game/live label', () {
      final stream = TwitchStream(
        id: '1',
        userId: 'u1',
        userLogin: 'nicehost',
        userName: 'NiceHost',
        gameName: 'Just Chatting',
        gameId: '509658',
        title: 'Friday chill',
        viewerCount: 1200,
        thumbnailUrl: 'https://example.com/{width}x{height}.jpg',
        startedAt: DateTime.utc(2026, 12, 3),
        isMature: false,
        language: 'en',
      );

      expect(
        streamCardSemanticsLabel(stream, now: DateTime.utc(2026, 12, 3, 2, 14)),
        'NiceHost. Friday chill. Just Chatting. Live, 1.2K viewers. Live 2h 14m',
      );
    });
  });

  group('home clip card semantics', () {
    test('builds a single channel/title/clip label', () {
      final clip = TwitchClip(
        id: 'clip-1',
        url: 'https://clips.twitch.tv/clip-1',
        embedUrl: 'https://clips.twitch.tv/embed?clip=clip-1',
        broadcasterId: 'u1',
        broadcasterName: 'NiceHost',
        creatorName: 'Clipper',
        videoId: 'v1',
        gameId: '509658',
        title: 'Friday clip',
        viewCount: 42,
        createdAt: DateTime.utc(2026, 12, 3),
        thumbnailUrl: 'https://example.com/{width}x{height}.jpg',
        duration: 30,
      );

      expect(
        clipCardSemanticsLabel(clip),
        'NiceHost. Friday clip. Clip, 42 views',
      );
    });
  });
}

void _noop() {}
