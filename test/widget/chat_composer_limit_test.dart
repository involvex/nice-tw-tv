import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nice_tv/features/chat/data/chat_composer_limits.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('clampChatMessage keeps 500 characters and drops the rest', () {
    expect(clampChatMessage('a' * 500).length, 500);
    expect(clampChatMessage('a' * 600).length, 500);
    expect(chatCounterVisible(400), isFalse);
    expect(chatCounterVisible(401), isTrue);
    expect(chatCharsRemaining(401), 99);
  });

  testWidgets('pasting 600 characters is clamped to 500', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatComposerField(
            controller: controller,
            enabled: true,
            hintText: 'Send a message',
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'x' * 600);
    await tester.pump();

    expect(controller.text.length, 500);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('remaining count appears after 400 characters', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatComposerField(
            controller: controller,
            enabled: true,
            hintText: 'Send a message',
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'y' * 400);
    await tester.pump();
    expect(find.text('100'), findsNothing);

    await tester.enterText(find.byType(TextField), 'y' * 401);
    await tester.pump();
    expect(find.text('99'), findsOneWidget);
  });
}
