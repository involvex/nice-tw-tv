import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nice_tv/core/theme/nice_tv_theme.dart';
import 'package:nice_tv/features/home/data/twitch_clip.dart';
import 'package:nice_tv/features/home/presentation/home_screen.dart';

TwitchClip _sampleClip() {
  return TwitchClip(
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
}

Widget _harness(TwitchClip clip) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: SizedBox(width: 360, child: ClipCard(clip: clip)),
          ),
        ),
      ),
      GoRoute(
        path: '/clip/:id',
        builder: (context, state) => Scaffold(
          appBar: AppBar(),
          body: Text('clip:${state.pathParameters['id']}'),
        ),
      ),
      GoRoute(
        path: '/profile/:login',
        builder: (context, state) => Scaffold(
          appBar: AppBar(),
          body: Text(
            'profile:${state.pathParameters['login']}'
            ':${state.uri.queryParameters['userId']}',
          ),
        ),
      ),
    ],
  );

  return MaterialApp.router(
    theme: ThemeData(extensions: const [NiceTvColors.standard]),
    routerConfig: router,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('watch and profile path helpers match clip routes', () {
    final clip = _sampleClip();
    expect(
      clipCardWatchPath(clip),
      '/clip/clip-1?title=Friday+clip&login=NiceHost',
    );
    expect(clipCardProfilePath(clip), '/profile/NiceHost?userId=u1');
  });

  test('path helpers encode reserved characters once', () {
    final clip = _sampleClip();
    final encoded = TwitchClip(
      id: 'a/b',
      url: clip.url,
      embedUrl: clip.embedUrl,
      broadcasterId: clip.broadcasterId,
      broadcasterName: 'Nice Host',
      creatorName: clip.creatorName,
      videoId: clip.videoId,
      gameId: clip.gameId,
      title: clip.title,
      viewCount: clip.viewCount,
      createdAt: clip.createdAt,
      thumbnailUrl: clip.thumbnailUrl,
      duration: clip.duration,
    );
    expect(clipCardWatchPath(encoded).startsWith('/clip/a%2Fb?'), isTrue);
    expect(clipCardProfilePath(encoded), '/profile/Nice%20Host?userId=u1');
  });

  testWidgets('swipe left opens clip without removing the card', (
    tester,
  ) async {
    final clip = _sampleClip();
    await tester.pumpWidget(_harness(clip));
    await tester.pumpAndSettle();

    final swipe = find.byKey(ValueKey('clip-card-swipe-${clip.id}'));
    expect(swipe, findsOneWidget);

    await tester.fling(swipe, const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('clip:clip-1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('clip-card-swipe-${clip.id}')), findsOneWidget);
  });

  testWidgets('swipe right opens profile without removing the card', (
    tester,
  ) async {
    final clip = _sampleClip();
    await tester.pumpWidget(_harness(clip));
    await tester.pumpAndSettle();

    final swipe = find.byKey(ValueKey('clip-card-swipe-${clip.id}'));

    await tester.fling(swipe, const Offset(400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('profile:NiceHost:u1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('clip-card-swipe-${clip.id}')), findsOneWidget);
  });

  testWidgets('tap still opens clip', (tester) async {
    final clip = _sampleClip();
    await tester.pumpWidget(_harness(clip));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('clip-card-swipe-${clip.id}')));
    await tester.pumpAndSettle();

    expect(find.text('clip:clip-1'), findsOneWidget);
  });

  testWidgets('exposes Watch and Profile custom semantics actions', (
    tester,
  ) async {
    final clip = _sampleClip();
    await tester.pumpWidget(_harness(clip));
    await tester.pumpAndSettle();

    final data = tester
        .getSemantics(find.bySemanticsLabel(clipCardSemanticsLabel(clip)))
        .getSemanticsData();
    final labels = {
      for (final id in data.customSemanticsActionIds ?? const <int>[])
        CustomSemanticsAction.getAction(id)?.label,
    };
    expect(labels, containsAll(['Watch', 'Profile']));
  });
}
