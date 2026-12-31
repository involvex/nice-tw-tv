import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nice_tv/features/watch/data/sleep_timer.dart';
import 'package:nice_tv/features/watch/presentation/sleep_timer_overlay.dart';

void main() {
  testWidgets('countdown overlay shows remaining time and cancels', (
    tester,
  ) async {
    var cancelled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleepTimerOverlay(
            label: 'Sleep 14:32',
            onCancel: () => cancelled = true,
          ),
        ),
      ),
    );

    expect(find.text('Sleep 14:32'), findsOneWidget);
    expect(find.byTooltip('Cancel sleep timer'), findsOneWidget);

    await tester.tap(find.byTooltip('Cancel sleep timer'));
    await tester.pump();
    expect(cancelled, isTrue);
  });

  testWidgets('fake timer schedules then cancel stops expiry', (tester) async {
    var expired = 0;
    final controller = SleepTimerController(
      onTick: () {},
      onExpire: () => expired++,
    );
    addTearDown(controller.dispose);

    controller.start(SleepTimerChoice.oneMinute);
    await tester.pump(const Duration(seconds: 30));
    expect(expired, 0);
    expect(controller.isActive, isTrue);

    controller.cancel();
    await tester.pump(const Duration(minutes: 1));
    expect(expired, 0);
  });
}
