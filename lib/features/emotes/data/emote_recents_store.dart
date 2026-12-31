import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nice_tv/features/emotes/data/emote.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kEmoteRecentsCap = 24;
const kEmoteFavoritesCap = 100;

String emoteStoreKey(Emote emote) => '${emote.provider.name}:${emote.name}';

class EmoteRecentsStore {
  EmoteRecentsStore(this._prefs);

  static const recentsKey = 'emote_recents';
  static const favoritesKey = 'emote_favorites';

  final SharedPreferences _prefs;

  List<String> readRecents() => _read(recentsKey);

  List<String> readFavorites() => _read(favoritesKey);

  Future<void> recordRecent(Emote emote) async {
    final key = emoteStoreKey(emote);
    final next = [key, ...readRecents().where((item) => item != key)];
    if (next.length > kEmoteRecentsCap) {
      next.removeRange(kEmoteRecentsCap, next.length);
    }
    await _prefs.setString(recentsKey, jsonEncode(next));
  }

  Future<void> toggleFavorite(Emote emote) async {
    final key = emoteStoreKey(emote);
    final current = readFavorites();
    final next = current.contains(key)
        ? current.where((item) => item != key).toList()
        : [key, ...current];
    if (next.length > kEmoteFavoritesCap) {
      next.removeRange(kEmoteFavoritesCap, next.length);
    }
    await _prefs.setString(favoritesKey, jsonEncode(next));
  }

  List<String> _read(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<String>().toList();
    } on Object {
      return const [];
    }
  }
}

class EmoteRecentsState {
  const EmoteRecentsState({this.recents = const [], this.favorites = const []});

  final List<String> recents;
  final List<String> favorites;

  bool isFavorite(Emote emote) => favorites.contains(emoteStoreKey(emote));
}

class EmoteRecentsController extends Notifier<EmoteRecentsState> {
  @override
  EmoteRecentsState build() {
    final store = EmoteRecentsStore(ref.watch(sharedPreferencesProvider));
    return EmoteRecentsState(
      recents: store.readRecents(),
      favorites: store.readFavorites(),
    );
  }

  EmoteRecentsStore get _store =>
      EmoteRecentsStore(ref.read(sharedPreferencesProvider));

  Future<void> recordFromMessage(String text, EmoteCatalog catalog) async {
    final store = _store;
    for (final token in text.split(RegExp(r'\s+'))) {
      if (token.isEmpty) continue;
      final emote = catalog[token];
      if (emote != null) {
        await store.recordRecent(emote);
      }
    }
    state = EmoteRecentsState(
      recents: store.readRecents(),
      favorites: store.readFavorites(),
    );
  }

  Future<void> toggleFavorite(Emote emote) async {
    final store = _store;
    await store.toggleFavorite(emote);
    state = EmoteRecentsState(
      recents: store.readRecents(),
      favorites: store.readFavorites(),
    );
  }
}

final emoteRecentsControllerProvider =
    NotifierProvider<EmoteRecentsController, EmoteRecentsState>(
      EmoteRecentsController.new,
    );

List<Emote> emotesForKeys(EmoteCatalog catalog, List<String> keys) {
  final byKey = {for (final emote in catalog.all) emoteStoreKey(emote): emote};
  return [
    for (final key in keys)
      if (byKey[key] != null) byKey[key]!,
  ];
}
