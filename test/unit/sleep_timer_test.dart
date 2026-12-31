import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/watch/data/sleep_timer.dart';

void main() {
  test('formatSleepCountdown pads minutes and seconds', () {
    expect(formatSleepCountdown(const Duration(seconds: 5)), '0:05');
    expect(
      formatSleepCountdown(const Duration(minutes: 14, seconds: 2)),
      '14:02',
    );
    expect(
      formatSleepCountdown(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
  });

  test('duration timer expires and cancel prevents expiry', () {
    var ticks = 0;
    var expired = 0;
    late void Function() fire;
    final controller = SleepTimerController(
      onTick: () => ticks++,
      onExpire: () => expired++,
      now: () => DateTime.utc(2026, 12, 31, 12),
      createPeriodic: (duration, callback) {
        fire = callback;
        return Timer(Duration.zero, () {});
      },
    );
    addTearDown(controller.dispose);

    controller.start(SleepTimerChoice.fifteen);
    expect(controller.choice, SleepTimerChoice.fifteen);
    expect(controller.overlayLabel, 'Sleep 15:00');

    controller.cancel();
    fire();
    expect(expired, 0);
    expect(controller.choice, SleepTimerChoice.off);

    var now = DateTime.utc(2026, 12, 31, 12);
    final expiring = SleepTimerController(
      onTick: () {},
      onExpire: () => expired++,
      now: () => now,
      createPeriodic: (duration, callback) {
        fire = callback;
        return Timer(Duration.zero, () {});
      },
    );
    addTearDown(expiring.dispose);
    expiring.start(SleepTimerChoice.oneMinute);
    now = now.add(const Duration(minutes: 1));
    fire();
    expect(expired, 1);
    expect(expiring.choice, SleepTimerChoice.off);
  });

  test('end of video expires only after playback ends', () {
    var expired = 0;
    final controller = SleepTimerController(
      onTick: () {},
      onExpire: () => expired++,
    );
    addTearDown(controller.dispose);

    controller.start(SleepTimerChoice.endOfVideo);
    expect(controller.overlayLabel, 'Sleep at end');
    controller.notifyPlaybackEnded();
    expect(expired, 1);
    expect(controller.choice, SleepTimerChoice.off);
  });
}
