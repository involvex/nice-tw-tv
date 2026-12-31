import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';
import 'package:nice_tv/features/emotes/data/emote.dart';
import 'package:nice_tv/features/emotes/data/emote_recents_store.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('picker shows Recent and Favorites tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final catalog = EmoteCatalog(
      byName: {
        'Kappa': const Emote(
          id: '1',
          name: 'Kappa',
          url: 'https://example.com/kappa.png',
          provider: EmoteProvider.twitch,
        ),
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          home: Scaffold(body: EmotePickerSheet(catalog: catalog)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);

    await tester.tap(find.text('Favorites'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No emotes'), findsOneWidget);
  });

  testWidgets('sending an emote records it in Recent', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final catalog = EmoteCatalog(
      byName: {
        'Kappa': const Emote(
          id: '1',
          name: 'Kappa',
          url: 'https://example.com/kappa.png',
          provider: EmoteProvider.twitch,
        ),
      },
    );

    late EmoteRecentsController controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: Consumer(
          builder: (context, ref, _) {
            controller = ref.read(emoteRecentsControllerProvider.notifier);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    await controller.recordFromMessage('hello Kappa', catalog);
    expect(EmoteRecentsStore(prefs).readRecents(), ['twitch:Kappa']);
  });
}
