import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/emotes/data/emote.dart';
import 'package:nice_tv/features/emotes/data/emote_recents_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Emote _emote(String name, {EmoteProvider provider = EmoteProvider.bttv}) {
  return Emote(
    id: name,
    name: name,
    url: 'https://example.com/$name.png',
    provider: provider,
  );
}

void main() {
  test('records recents most-recent first and caps the list', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = EmoteRecentsStore(prefs);

    for (var i = 0; i < 26; i++) {
      await store.recordRecent(_emote('e$i'));
    }
    await store.recordRecent(_emote('e10'));

    final recents = store.readRecents();
    expect(recents.first, 'bttv:e10');
    expect(recents.length, kEmoteRecentsCap);
    expect(recents.contains('bttv:e0'), isFalse);
  });

  test('toggles favorites and caps the list', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = EmoteRecentsStore(prefs);
    final kappa = _emote('Kappa', provider: EmoteProvider.twitch);

    await store.toggleFavorite(kappa);
    expect(store.readFavorites(), ['twitch:Kappa']);
    await store.toggleFavorite(kappa);
    expect(store.readFavorites(), isEmpty);

    for (var i = 0; i < 102; i++) {
      await store.toggleFavorite(_emote('f$i'));
    }
    expect(store.readFavorites().length, kEmoteFavoritesCap);
  });
}
