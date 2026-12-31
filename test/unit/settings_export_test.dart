import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/settings/data/settings_export.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';

void main() {
  group('settings export', () {
    test('round-trips all fields', () {
      final settings = AppSettings(
        themeMode: ThemeMode.dark,
        accentArgb: 0xFF9146FF,
        chatDensity: 0,
        videoQuality: '1080p',
        discoveryLanguage: 'en',
        discoveryHideMature: true,
        discoverySortOrder: 'recentlyStarted',
        videoVolume: 0.5,
        videoMuted: true,
        playbackSpeed: 1.25,
        highContrast: true,
        quietHoursEnabled: true,
        quietHoursStart: 23 * 60,
        quietHoursEnd: 6 * 60,
        liveAlertSound: false,
        liveAlertVibration: false,
        autoEnterPip: false,
        keepScreenOn: false,
      );

      final restored = parseExportPayload(buildExportPayload(settings));
      expect(restored, isNotNull);
      expect(restored!.themeMode, ThemeMode.dark);
      expect(restored.accentArgb, 0xFF9146FF);
      expect(restored.chatDensity, 0);
      expect(restored.videoQuality, '1080p');
      expect(restored.discoveryLanguage, 'en');
      expect(restored.discoveryHideMature, isTrue);
      expect(restored.discoverySortOrder, 'recentlyStarted');
      expect(restored.videoVolume, 0.5);
      expect(restored.videoMuted, isTrue);
      expect(restored.playbackSpeed, 1.25);
      expect(restored.highContrast, isTrue);
      expect(restored.quietHoursEnabled, isTrue);
      expect(restored.quietHoursStart, 23 * 60);
      expect(restored.quietHoursEnd, 6 * 60);
      expect(restored.liveAlertSound, isFalse);
      expect(restored.liveAlertVibration, isFalse);
      expect(restored.chatTimestamps, false);
      expect(restored.maskLinks, false);
      expect(restored.autoEnterPip, isFalse);
      expect(restored.keepScreenOn, isFalse);
    });

    test('defaults for omitted fields', () {
      final restored = parseExportPayload(
        '{"version":1,"themeMode":"system",'
        '"accentArgb":4280844966,"chatDensity":1,"videoQuality":"auto"}',
      );
      expect(restored, isNotNull);
      expect(restored!.discoveryHideMature, isFalse);
      expect(restored.videoVolume, 0.7);
      expect(restored.highContrast, isFalse);
      expect(restored.chatTimestamps, isFalse);
      expect(restored.maskLinks, isFalse);
      expect(restored.quietHoursEnabled, isFalse);
      expect(restored.liveAlertSound, isTrue);
      expect(restored.liveAlertVibration, isTrue);
      expect(restored.autoEnterPip, isTrue);
      expect(restored.keepScreenOn, isTrue);
    });

    test('returns null for malformed input', () {
      expect(parseExportPayload('not json'), isNull);
      expect(parseExportPayload('{"version":2}'), isNull);
    });
  });

  group('settings reset defaults', () {
    test('defaults match a fresh-install AppSettings mapping', () {
      const defaults = AppSettings.defaults;
      expect(defaults.themeMode, ThemeMode.system);
      expect(defaults.accentArgb, 0xFF1FA2A6);
      expect(defaults.chatDensity, 1);
      expect(defaults.videoQuality, 'auto');
      expect(defaults.discoveryLanguage, isNull);
      expect(defaults.discoveryHideMature, isFalse);
      expect(defaults.discoverySortOrder, 'viewerCount');
      expect(defaults.videoVolume, 0.7);
      expect(defaults.videoMuted, isFalse);
      expect(defaults.playbackSpeed, 1.0);
      expect(defaults.highContrast, isFalse);
      expect(defaults.quietHoursEnabled, isFalse);
      expect(defaults.quietHoursStart, 22 * 60);
      expect(defaults.quietHoursEnd, 7 * 60);
      expect(defaults.liveAlertSound, isTrue);
      expect(defaults.liveAlertVibration, isTrue);
      expect(defaults.chatTimestamps, isFalse);
      expect(defaults.maskLinks, isFalse);
      expect(defaults.chatFontSizeScale, 1.0);
      expect(defaults.chatFontFamily, 'Segoe UI');
      expect(defaults.autoAdvanceNext, isFalse);
      expect(defaults.autoEnterPip, isTrue);
      expect(defaults.keepScreenOn, isTrue);
    });

    test('export payload round-trips defaults', () {
      final restored = parseExportPayload(
        buildExportPayload(AppSettings.defaults),
      );
      expect(restored, isNotNull);
      expect(restored!.themeMode, AppSettings.defaults.themeMode);
      expect(restored.accentArgb, AppSettings.defaults.accentArgb);
      expect(restored.chatDensity, AppSettings.defaults.chatDensity);
      expect(restored.videoQuality, AppSettings.defaults.videoQuality);
      expect(restored.liveAlertSound, AppSettings.defaults.liveAlertSound);
      expect(restored.chatFontFamily, AppSettings.defaults.chatFontFamily);
    });
  });
}
