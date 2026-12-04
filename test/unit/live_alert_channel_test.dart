import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/notifications/data/local_push_service.dart';

void main() {
  group('liveAlertChannelId', () {
    test('encodes sound and vibration flags', () {
      expect(
        liveAlertChannelId(playSound: true, enableVibration: true),
        'live_alerts_s1_v1',
      );
      expect(
        liveAlertChannelId(playSound: false, enableVibration: true),
        'live_alerts_s0_v1',
      );
      expect(
        liveAlertChannelId(playSound: true, enableVibration: false),
        'live_alerts_s1_v0',
      );
      expect(
        liveAlertChannelId(playSound: false, enableVibration: false),
        'live_alerts_s0_v0',
      );
    });
  });
}
