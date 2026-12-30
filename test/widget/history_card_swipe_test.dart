import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/history/data/history_entry.dart';
import 'package:nice_tv/features/history/presentation/history_screen.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

HistoryEntry _sampleEntry() {
  return HistoryEntry(
    userLogin: 'nicehost',
    userName: 'NiceHost',
    title: 'Friday chill',
    gameName: 'Just Chatting',
    thumbnailUrl: 'https://example.com/thumb.jpg',
    watchedAt: DateTime.utc(2026, 12, 3, 18),
    streamId: 'u1',
  );
}

Future<Widget> _harness() async {
  final entry = _sampleEntry();
  SharedPreferences.setMockInitialValues({
    'watch_history': jsonEncode([entry.toJson()]),
  });
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const MaterialApp(home: HistoryScreen()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('swipe left removes a history card and Undo restores it', (
    tester,
  ) async {
    await tester.pumpWidget(await _harness());
    await tester.pumpAndSettle();

    final entry = _sampleEntry();
    final card = find.byKey(
      ValueKey(
        'history-card-${entry.userLogin}-${entry.watchedAt.toIso8601String()}',
      ),
    );
    expect(card, findsOneWidget);
    expect(find.text('Friday chill'), findsOneWidget);

    await tester.fling(card, const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Friday chill'), findsNothing);
    expect(find.text('Removed from history'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Friday chill'), findsOneWidget);
  });
}
