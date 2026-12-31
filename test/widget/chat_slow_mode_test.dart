import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nice_tv/features/chat/data/irc_message.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';

void main() {
  test('RoomState keeps slow-mode seconds from ROOMSTATE', () {
    final state = RoomState.fromIrcTags({'slow': '12'});
    expect(state.slow, isTrue);
    expect(state.slowSeconds, 12);
  });

  testWidgets('Send stays disabled while the cooldown is active', (
    tester,
  ) async {
    var sends = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatSendButton(
            enabled: false,
            cooldownSeconds: 8,
            onPressed: () => sends++,
          ),
        ),
      ),
    );

    expect(find.text('8'), findsOneWidget);
    expect(find.byTooltip('Wait 8 seconds to send'), findsOneWidget);

    await tester.tap(find.byType(ChatSendButton));
    await tester.pump();
    expect(sends, 0);
  });
}
