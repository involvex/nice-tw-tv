import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/history/data/history_entry.dart';
import 'package:nice_tv/features/history/data/history_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

HistoryEntry _entry({
  required String login,
  required DateTime watchedAt,
  String? title,
}) {
  return HistoryEntry(
    userLogin: login,
    userName: login,
    title: title ?? '$login stream',
    thumbnailUrl: 'https://example.com/$login.jpg',
    watchedAt: watchedAt,
  );
}

void main() {
  group('HistoryStore.removeEntry', () {
    test('removes the matching login and watchedAt', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = HistoryStore(prefs);
      final first = _entry(
        login: 'alice',
        watchedAt: DateTime.utc(2026, 12, 3, 10),
      );
      final second = _entry(
        login: 'bob',
        watchedAt: DateTime.utc(2026, 12, 3, 11),
      );
      final third = _entry(
        login: 'alice',
        watchedAt: DateTime.utc(2026, 12, 3, 12),
      );

      await store.add(third);
      await store.add(second);
      await store.add(first);
      expect(store.readAll().map((e) => e.userLogin).toList(), [
        'alice',
        'bob',
        'alice',
      ]);

      await store.removeEntry(second);
      expect(store.readAll().map((e) => e.userLogin).toList(), [
        'alice',
        'alice',
      ]);
      expect(store.readAll().map((e) => e.watchedAt).toList(), [
        first.watchedAt,
        third.watchedAt,
      ]);
    });

    test('no-ops when the entry is missing', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = HistoryStore(prefs);
      final kept = _entry(
        login: 'alice',
        watchedAt: DateTime.utc(2026, 12, 3, 10),
      );
      await store.add(kept);

      await store.removeEntry(
        _entry(login: 'bob', watchedAt: DateTime.utc(2026, 12, 3, 11)),
      );
      expect(store.readAll(), hasLength(1));
      expect(store.readAll().first.userLogin, 'alice');
    });
  });
}
