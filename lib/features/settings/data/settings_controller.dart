import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nice_tv/core/storage/app_storage.dart';
import 'package:nice_tv/core/theme/nice_tv_theme.dart';
import 'package:nice_tv/features/auth/data/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.accentArgb,
    required this.chatDensity,
    required this.videoQuality,
    this.discoveryLanguage,
    this.discoveryHideMature = false,
    this.discoverySortOrder = 'viewerCount',
    this.videoVolume = 0.7,
    this.videoMuted = false,
    this.playbackSpeed = 1.0,
    this.highContrast = false,
    this.quietHoursEnabled = false,
    this.quietHoursStart = 22 * 60,
    this.quietHoursEnd = 7 * 60,
    this.liveAlertSound = true,
    this.liveAlertVibration = true,
    this.chatTimestamps = false,
    this.maskLinks = false,
    this.chatFontSizeScale = 1.0,
    this.chatFontFamily = 'Segoe UI',
    this.autoAdvanceNext = false,
    this.autoEnterPip = true,
    this.keepScreenOn = true,
  });

  final ThemeMode themeMode;
  final int accentArgb;
  final int chatDensity;
  final String videoQuality;
  final String? discoveryLanguage;
  final bool discoveryHideMature;
  final String discoverySortOrder;
  final double videoVolume;
  final bool videoMuted;
  final double playbackSpeed;
  final bool highContrast;
  final bool quietHoursEnabled;
  final int quietHoursStart;
  final int quietHoursEnd;
  final bool liveAlertSound;
  final bool liveAlertVibration;
  final bool chatTimestamps;
  final bool maskLinks;
  final double chatFontSizeScale;
  final String chatFontFamily;
  final bool autoAdvanceNext;
  final bool autoEnterPip;
  final bool keepScreenOn;

  Color get accent => Color(accentArgb);

  /// Matches [SettingsStorage] fallbacks for a fresh install.
  static const defaults = AppSettings(
    themeMode: ThemeMode.system,
    accentArgb: 0xFF1FA2A6,
    chatDensity: 1,
    videoQuality: 'auto',
  );

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? accentArgb,
    int? chatDensity,
    String? videoQuality,
    String? discoveryLanguage,
    bool? discoveryHideMature,
    String? discoverySortOrder,
    double? videoVolume,
    bool? videoMuted,
    double? playbackSpeed,
    bool? highContrast,
    bool? quietHoursEnabled,
    int? quietHoursStart,
    int? quietHoursEnd,
    bool? liveAlertSound,
    bool? liveAlertVibration,
    bool? chatTimestamps,
    bool? maskLinks,
    double? chatFontSizeScale,
    String? chatFontFamily,
    bool? autoAdvanceNext,
    bool? autoEnterPip,
    bool? keepScreenOn,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accentArgb: accentArgb ?? this.accentArgb,
      chatDensity: chatDensity ?? this.chatDensity,
      videoQuality: videoQuality ?? this.videoQuality,
      discoveryLanguage: discoveryLanguage ?? this.discoveryLanguage,
      discoveryHideMature: discoveryHideMature ?? this.discoveryHideMature,
      discoverySortOrder: discoverySortOrder ?? this.discoverySortOrder,
      videoVolume: videoVolume ?? this.videoVolume,
      videoMuted: videoMuted ?? this.videoMuted,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      highContrast: highContrast ?? this.highContrast,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      liveAlertSound: liveAlertSound ?? this.liveAlertSound,
      liveAlertVibration: liveAlertVibration ?? this.liveAlertVibration,
      chatTimestamps: chatTimestamps ?? this.chatTimestamps,
      maskLinks: maskLinks ?? this.maskLinks,
      chatFontSizeScale: chatFontSizeScale ?? this.chatFontSizeScale,
      chatFontFamily: chatFontFamily ?? this.chatFontFamily,
      autoAdvanceNext: autoAdvanceNext ?? this.autoAdvanceNext,
      autoEnterPip: autoEnterPip ?? this.autoEnterPip,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    );
  }

  static ThemeMode parseThemeMode(String raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String themeModeToString(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }

  static bool canModerateChat(AuthSession? session) =>
      session?.isLoggedIn == true;
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main');
});

final settingsStorageProvider = Provider<SettingsStorage>((ref) {
  return SettingsStorage(ref.watch(sharedPreferencesProvider));
});

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final storage = ref.watch(settingsStorageProvider);
    return AppSettings(
      themeMode: AppSettings.parseThemeMode(storage.themeMode),
      accentArgb: storage.accentArgb,
      chatDensity: storage.chatDensity,
      videoQuality: storage.videoQuality,
      discoveryLanguage: storage.discoveryLanguage,
      discoveryHideMature: storage.discoveryHideMature,
      discoverySortOrder: storage.discoverySortOrder,
      videoVolume: storage.videoVolume,
      videoMuted: storage.videoMuted,
      playbackSpeed: storage.playbackSpeed,
      highContrast: storage.highContrast,
      quietHoursEnabled: storage.quietHoursEnabled,
      quietHoursStart: storage.quietHoursStart,
      quietHoursEnd: storage.quietHoursEnd,
      liveAlertSound: storage.liveAlertSound,
      liveAlertVibration: storage.liveAlertVibration,
      chatTimestamps: storage.chatTimestamps,
      maskLinks: storage.maskLinks,
      chatFontSizeScale: storage.chatFontSizeScale,
      chatFontFamily: storage.chatFontFamily,
      autoAdvanceNext: storage.autoAdvanceNext,
      autoEnterPip: storage.autoEnterPip,
      keepScreenOn: storage.keepScreenOn,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await ref
        .read(settingsStorageProvider)
        .setThemeMode(AppSettings.themeModeToString(mode));
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setAccent(Color color) async {
    final argb = color.toARGB32();
    await ref.read(settingsStorageProvider).setAccentArgb(argb);
    state = state.copyWith(accentArgb: argb);
  }

  Future<void> setChatDensity(int density) async {
    await ref.read(settingsStorageProvider).setChatDensity(density);
    state = state.copyWith(chatDensity: density);
  }

  Future<void> setVideoQuality(String quality) async {
    await ref.read(settingsStorageProvider).setVideoQuality(quality);
    state = state.copyWith(videoQuality: quality);
  }

  Future<void> setDiscoveryLanguage(String? language) async {
    await ref.read(settingsStorageProvider).setDiscoveryLanguage(language);
    state = state.copyWith(discoveryLanguage: language);
  }

  Future<void> setDiscoveryHideMature(bool hide) async {
    await ref.read(settingsStorageProvider).setDiscoveryHideMature(hide);
    state = state.copyWith(discoveryHideMature: hide);
  }

  Future<void> setDiscoverySortOrder(String sortOrder) async {
    await ref.read(settingsStorageProvider).setDiscoverySortOrder(sortOrder);
    state = state.copyWith(discoverySortOrder: sortOrder);
  }

  Future<void> setVideoVolume(double volume) async {
    await ref.read(settingsStorageProvider).setVideoVolume(volume);
    state = state.copyWith(videoVolume: volume);
  }

  Future<void> setVideoMuted(bool muted) async {
    // Mute is per-session only — do not persist to storage.
    // This prevents muting one stream from muting all subsequent streams.
    state = state.copyWith(videoMuted: muted);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    await ref.read(settingsStorageProvider).setPlaybackSpeed(speed);
    state = state.copyWith(playbackSpeed: speed);
  }

  Future<void> setHighContrast(bool value) async {
    await ref.read(settingsStorageProvider).setHighContrast(value);
    state = state.copyWith(highContrast: value);
  }

  Future<void> setQuietHoursEnabled(bool value) async {
    await ref.read(settingsStorageProvider).setQuietHoursEnabled(value);
    state = state.copyWith(quietHoursEnabled: value);
  }

  Future<void> setQuietHours({required int start, required int end}) async {
    await ref
        .read(settingsStorageProvider)
        .setQuietHours(start: start, end: end);
    state = state.copyWith(quietHoursStart: start, quietHoursEnd: end);
  }

  Future<void> setLiveAlertSound(bool value) async {
    await ref.read(settingsStorageProvider).setLiveAlertSound(value);
    state = state.copyWith(liveAlertSound: value);
  }

  Future<void> setLiveAlertVibration(bool value) async {
    await ref.read(settingsStorageProvider).setLiveAlertVibration(value);
    state = state.copyWith(liveAlertVibration: value);
  }

  Future<void> setChatTimestamps(bool value) async {
    await ref.read(settingsStorageProvider).setChatTimestamps(value);
    state = state.copyWith(chatTimestamps: value);
  }

  Future<void> setMaskLinks(bool value) async {
    await ref.read(settingsStorageProvider).setMaskLinks(value);
    state = state.copyWith(maskLinks: value);
  }

  Future<void> setChatFontSizeScale(double value) async {
    await ref.read(settingsStorageProvider).setChatFontSizeScale(value);
    state = state.copyWith(chatFontSizeScale: value);
  }

  Future<void> setChatFontFamily(String value) async {
    await ref.read(settingsStorageProvider).setChatFontFamily(value);
    state = state.copyWith(chatFontFamily: value);
  }

  Future<void> setAutoAdvanceNext(bool value) async {
    await ref.read(settingsStorageProvider).setAutoAdvanceNext(value);
    state = state.copyWith(autoAdvanceNext: value);
  }

  Future<void> setAutoEnterPip(bool value) async {
    await ref.read(settingsStorageProvider).setAutoEnterPip(value);
    state = state.copyWith(autoEnterPip: value);
  }

  Future<void> setKeepScreenOn(bool value) async {
    await ref.read(settingsStorageProvider).setKeepScreenOn(value);
    state = state.copyWith(keepScreenOn: value);
  }

  Future<void> applySettings(AppSettings next) async {
    final storage = ref.read(settingsStorageProvider);
    await storage.setThemeMode(AppSettings.themeModeToString(next.themeMode));
    await storage.setAccentArgb(next.accentArgb);
    await storage.setChatDensity(next.chatDensity);
    await storage.setVideoQuality(next.videoQuality);
    await storage.setDiscoveryLanguage(next.discoveryLanguage);
    await storage.setDiscoveryHideMature(next.discoveryHideMature);
    await storage.setDiscoverySortOrder(next.discoverySortOrder);
    await storage.setVideoVolume(next.videoVolume);
    await storage.setVideoMuted(next.videoMuted);
    await storage.setPlaybackSpeed(next.playbackSpeed);
    await storage.setHighContrast(next.highContrast);
    await storage.setQuietHoursEnabled(next.quietHoursEnabled);
    await storage.setQuietHours(
      start: next.quietHoursStart,
      end: next.quietHoursEnd,
    );
    await storage.setLiveAlertSound(next.liveAlertSound);
    await storage.setLiveAlertVibration(next.liveAlertVibration);
    await storage.setChatTimestamps(next.chatTimestamps);
    await storage.setMaskLinks(next.maskLinks);
    await storage.setChatFontSizeScale(next.chatFontSizeScale);
    await storage.setChatFontFamily(next.chatFontFamily);
    await storage.setAutoAdvanceNext(next.autoAdvanceNext);
    await storage.setAutoEnterPip(next.autoEnterPip);
    await storage.setKeepScreenOn(next.keepScreenOn);
    state = next;
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

const accentChoices = <Color>[
  kNiceTvSeed,
  kTwitchPurple,
  Color(0xFFE85D04),
  Color(0xFF2A9D8F),
  Color(0xFF4CC9F0),
  Color(0xFFF72585),
];

/// Accessible labels for [accentChoices] swatches (same order).
const accentChoiceLabels = <String>[
  'Teal',
  'Twitch purple',
  'Orange',
  'Sea green',
  'Sky blue',
  'Magenta',
];
