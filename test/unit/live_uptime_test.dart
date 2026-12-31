import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/home/data/live_uptime.dart';

void main() {
  final started = DateTime.utc(2026, 12, 3, 12);

  test('formats minutes under one hour', () {
    expect(
      formatLiveUptime(started, now: started.add(const Duration(minutes: 14))),
      'Live 14m',
    );
  });

  test('formats hours and minutes', () {
    expect(
      formatLiveUptime(
        started,
        now: started.add(const Duration(hours: 2, minutes: 14)),
      ),
      'Live 2h 14m',
    );
  });

  test('formats days and leftover hours', () {
    expect(
      formatLiveUptime(
        started,
        now: started.add(const Duration(days: 1, hours: 3)),
      ),
      'Live 1d 3h',
    );
  });

  test('clamps future start times to zero', () {
    expect(
      formatLiveUptime(
        started,
        now: started.subtract(const Duration(minutes: 5)),
      ),
      'Live 0m',
    );
  });
}
