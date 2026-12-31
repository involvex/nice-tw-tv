import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nice_tv/features/chat/data/badge_catalog.dart';
import 'package:nice_tv/features/chat/data/irc_message.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';
import 'package:nice_tv/features/emotes/data/emote.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ChatMessage message() {
    return ChatMessage(
      id: 'm1',
      channel: 'chan',
      login: 'viewer',
      displayName: 'Viewer',
      message: 'Hello world',
      color: '#FF0000',
      isAction: false,
      timestamp: DateTime.utc(2026, 12, 3),
    );
  }

  Future<void> pumpTile(WidgetTester tester, {VoidCallback? onReply}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMessageTile(
            message: message(),
            catalog: EmoteCatalog(),
            badges: BadgeCatalog(),
            fontSize: 14,
            onReply: onReply,
          ),
        ),
      ),
    );
  }

  testWidgets('long-press sheet Reply still invokes onReply', (tester) async {
    var replyCount = 0;
    await pumpTile(tester, onReply: () => replyCount++);

    await tester.longPress(find.byType(ChatMessageTile));
    await tester.pumpAndSettle();

    expect(find.text('Reply'), findsOneWidget);
    expect(find.text('Copy text'), findsOneWidget);

    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();

    expect(replyCount, 1);
  });

  testWidgets('long-press sheet Copy text writes the raw message', (
    tester,
  ) async {
    String? clipboardText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboardText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    await pumpTile(tester, onReply: () {});
    await tester.longPress(find.byType(ChatMessageTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy text'));
    await tester.pumpAndSettle();

    expect(clipboardText, 'Hello world');
  });
}
