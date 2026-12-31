import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nice_tv/core/theme/nice_tv_theme.dart';
import 'package:nice_tv/features/home/data/twitch_stream.dart';
import 'package:nice_tv/features/home/presentation/home_screen.dart';

TwitchStream _sampleStream() {
  return TwitchStream(
    id: 'stream-1',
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
}

Widget _harness(TwitchStream stream) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: SizedBox(width: 360, child: StreamCard(stream: stream)),
          ),
        ),
      ),
      GoRoute(
        path: '/watch/:login',
        builder: (context, state) => Scaffold(
          appBar: AppBar(),
          body: Text('watch:${state.pathParameters['login']}'),
        ),
      ),
      GoRoute(
        path: '/profile/:login',
        builder: (context, state) => Scaffold(
          appBar: AppBar(),
          body: Text('profile:${state.pathParameters['login']}'),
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

  test('watch and profile path helpers match tap routes', () {
    final stream = _sampleStream();
    expect(
      streamCardWatchPath(stream),
      '/watch/nicehost?title=Friday+chill&userId=u1&gameId=509658',
    );
    expect(streamCardProfilePath(stream), '/profile/nicehost?userId=u1');
  });

  test('path helpers encode reserved characters once', () {
    final stream = _sampleStream().copyWith(userLogin: 'a/b');
    expect(streamCardWatchPath(stream).startsWith('/watch/a%2Fb?'), isTrue);
    expect(streamCardProfilePath(stream), '/profile/a%2Fb?userId=u1');
  });

  testWidgets('swipe left opens watch without removing the card', (
    tester,
  ) async {
    final stream = _sampleStream();
    await tester.pumpWidget(_harness(stream));
    await tester.pumpAndSettle();

    final swipe = find.byKey(ValueKey('stream-card-swipe-${stream.id}'));
    expect(swipe, findsOneWidget);
    expect(
      find.bySemanticsLabel(streamCardSemanticsLabel(stream)),
      findsOneWidget,
    );

    // Negative X = endToStart → Watch.
    await tester.fling(swipe, const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('watch:nicehost'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('stream-card-swipe-${stream.id}')),
      findsOneWidget,
    );
  });

  testWidgets('swipe right opens profile without removing the card', (
    tester,
  ) async {
    final stream = _sampleStream();
    await tester.pumpWidget(_harness(stream));
    await tester.pumpAndSettle();

    final swipe = find.byKey(ValueKey('stream-card-swipe-${stream.id}'));

    // Positive X = startToEnd → Profile.
    await tester.fling(swipe, const Offset(400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('profile:nicehost'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('stream-card-swipe-${stream.id}')),
      findsOneWidget,
    );
  });

  testWidgets('live card chip includes uptime', (tester) async {
    final stream = _sampleStream();
    await tester.pumpWidget(_harness(stream));
    await tester.pumpAndSettle();

    expect(find.textContaining('LIVE · 1.2K · Live'), findsOneWidget);
  });

  testWidgets('tap still opens watch', (tester) async {
    final stream = _sampleStream();
    await tester.pumpWidget(_harness(stream));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('stream-card-swipe-${stream.id}')));
    await tester.pumpAndSettle();

    expect(find.text('watch:nicehost'), findsOneWidget);
  });

  testWidgets('exposes Watch and Profile custom semantics actions', (
    tester,
  ) async {
    final stream = _sampleStream();
    await tester.pumpWidget(_harness(stream));
    await tester.pumpAndSettle();

    final data = tester
        .getSemantics(find.bySemanticsLabel(streamCardSemanticsLabel(stream)))
        .getSemanticsData();
    final labels = {
      for (final id in data.customSemanticsActionIds ?? const <int>[])
        CustomSemanticsAction.getAction(id)?.label,
    };
    expect(labels, containsAll(['Watch', 'Profile']));
  });
}
