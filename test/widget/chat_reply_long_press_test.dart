import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/chat/data/badge_catalog.dart';
import 'package:nice_tv/features/chat/data/irc_message.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';
import 'package:nice_tv/features/emotes/data/emote.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('long-press on chat row still invokes onReply', (tester) async {
    var replyCount = 0;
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
            onReply: () => replyCount++,
          ),
        ),
      ),
    );

    await tester.longPress(find.byType(ChatMessageTile));
    await tester.pump();

    expect(replyCount, 1);
  });
}
