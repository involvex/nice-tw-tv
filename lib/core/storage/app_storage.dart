import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Twitch OAuth session that can be active or parked inactive.
class StoredTwitchAccount {
  const StoredTwitchAccount({
    required this.token,
    required this.login,
    required this.userId,
  });

  final String token;
  final String login;
  final String userId;

  Map<String, String> toJson() => {
    'token': token,
    'login': login,
    'userId': userId,
  };

  factory StoredTwitchAccount.fromJson(Map<String, dynamic> json) {
    return StoredTwitchAccount(
      token: json['token'] as String? ?? '',
      login: json['login'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
    );
  }

  bool get isValid => token.isNotEmpty && login.isNotEmpty && userId.isNotEmpty;
}

class TokenStorage {
  TokenStorage({FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  static const _userTokenKey = 'twitch_user_access_token';
  static const _userLoginKey = 'twitch_user_login';
  static const _userIdKey = 'twitch_user_id';
  static const _inactiveAccountsKey = 'twitch_inactive_accounts';

  /// Max parked (inactive) accounts in addition to the active session.
  static const maxInactiveAccounts = 4;

  final FlutterSecureStorage _secure;

  Future<String?> readUserToken() => _secure.read(key: _userTokenKey);

  Future<void> writeUserSession({
    required String token,
    required String login,
    required String userId,
  }) async {
    await _secure.write(key: _userTokenKey, value: token);
    await _secure.write(key: _userLoginKey, value: login);
    await _secure.write(key: _userIdKey, value: userId);
  }

  Future<String?> readLogin() => _secure.read(key: _userLoginKey);

  Future<String?> readUserId() => _secure.read(key: _userIdKey);

  Future<void> clearUserSession() async {
    await _secure.delete(key: _userTokenKey);
    await _secure.delete(key: _userLoginKey);
    await _secure.delete(key: _userIdKey);
  }

  Future<StoredTwitchAccount?> readActiveAccount() async {
    final token = await readUserToken();
    final login = await readLogin();
    final userId = await readUserId();
    if (token == null ||
        token.isEmpty ||
        login == null ||
        login.isEmpty ||
        userId == null ||
        userId.isEmpty) {
      return null;
    }
    return StoredTwitchAccount(token: token, login: login, userId: userId);
  }

  Future<List<StoredTwitchAccount>> readInactiveAccounts() async {
    final raw = await _secure.read(key: _inactiveAccountsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (e) => StoredTwitchAccount.fromJson(Map<String, dynamic>.from(e)),
          )
          .where((a) => a.isValid)
          .toList();
    } on Object {
      return const [];
    }
  }

  Future<void> writeInactiveAccounts(List<StoredTwitchAccount> accounts) async {
    final deduped = <String, StoredTwitchAccount>{};
    for (final account in accounts) {
      if (!account.isValid) continue;
      deduped[account.userId] = account;
    }
    final list = deduped.values.take(maxInactiveAccounts).toList();
    if (list.isEmpty) {
      await _secure.delete(key: _inactiveAccountsKey);
      return;
    }
    await _secure.write(
      key: _inactiveAccountsKey,
      value: jsonEncode(list.map((a) => a.toJson()).toList()),
    );
  }

  /// Parks [account] in the inactive list (deduped by userId, capped).
  Future<void> parkAccount(StoredTwitchAccount account) async {
    if (!account.isValid) return;
    final inactive = await readInactiveAccounts();
    final next = [
      account,
      ...inactive.where((a) => a.userId != account.userId),
    ];
    await writeInactiveAccounts(next);
  }

  Future<void> removeInactiveAccount(String userId) async {
    final inactive = await readInactiveAccounts();
    await writeInactiveAccounts(
      inactive.where((a) => a.userId != userId).toList(),
    );
  }
}

class SettingsStorage {
  SettingsStorage(this._prefs);

  final SharedPreferences _prefs;

  static const themeModeKey = 'theme_mode';
  static const accentKey = 'accent_color';
  static const chatDensityKey = 'chat_density';
  static const videoQualityKey = 'video_quality';
  static const discoveryLanguageKey = 'discovery_language';
  static const discoveryHideMatureKey = 'discovery_hide_mature';
  static const discoverySortOrderKey = 'discovery_sort_order';
  static const videoVolumeKey = 'video_volume';
  static const videoMutedKey = 'video_muted';
  static const playbackSpeedKey = 'playback_speed';
  static const highContrastKey = 'high_contrast';
  static const quietHoursEnabledKey = 'quiet_hours_enabled';
  static const quietHoursStartKey = 'quiet_hours_start';
  static const quietHoursEndKey = 'quiet_hours_end';
  static const liveAlertSoundKey = 'live_alert_sound';
  static const liveAlertVibrationKey = 'live_alert_vibration';
  static const chatFontSizeScaleKey = 'chat_font_size_scale';
  static const chatFontFamilyKey = 'chat_font_family';
  static const chatTimestampsKey = 'chat_timestamps';
  static const maskLinksKey = 'mask_links';
  static const autoAdvanceNextKey = 'auto_advance_next';
  static const autoEnterPipKey = 'auto_enter_pip';
  static const keepScreenOnKey = 'keep_screen_on';

  String get themeMode => _prefs.getString(themeModeKey) ?? 'system';

  Future<void> setThemeMode(String value) =>
      _prefs.setString(themeModeKey, value);

  int get accentArgb => _prefs.getInt(accentKey) ?? 0xFF1FA2A6;

  Future<void> setAccentArgb(int value) => _prefs.setInt(accentKey, value);

  /// 0 compact, 1 comfortable, 2 spacious
  int get chatDensity => _prefs.getInt(chatDensityKey) ?? 1;

  Future<void> setChatDensity(int value) =>
      _prefs.setInt(chatDensityKey, value);

  String get videoQuality => _prefs.getString(videoQualityKey) ?? 'auto';

  Future<void> setVideoQuality(String value) =>
      _prefs.setString(videoQualityKey, value);

  String? get discoveryLanguage => _prefs.getString(discoveryLanguageKey);

  Future<void> setDiscoveryLanguage(String? value) async {
    if (value == null) {
      await _prefs.remove(discoveryLanguageKey);
    } else {
      await _prefs.setString(discoveryLanguageKey, value);
    }
  }

  bool get discoveryHideMature =>
      _prefs.getBool(discoveryHideMatureKey) ?? false;

  Future<void> setDiscoveryHideMature(bool value) =>
      _prefs.setBool(discoveryHideMatureKey, value);

  String get discoverySortOrder =>
      _prefs.getString(discoverySortOrderKey) ?? 'viewerCount';

  Future<void> setDiscoverySortOrder(String value) =>
      _prefs.setString(discoverySortOrderKey, value);

  double get videoVolume => _prefs.getDouble(videoVolumeKey) ?? 0.7;

  Future<void> setVideoVolume(double value) =>
      _prefs.setDouble(videoVolumeKey, value);

  bool get videoMuted => _prefs.getBool(videoMutedKey) ?? false;

  Future<void> setVideoMuted(bool value) =>
      _prefs.setBool(videoMutedKey, value);

  double get playbackSpeed => _prefs.getDouble(playbackSpeedKey) ?? 1.0;

  Future<void> setPlaybackSpeed(double value) =>
      _prefs.setDouble(playbackSpeedKey, value);

  bool get highContrast => _prefs.getBool(highContrastKey) ?? false;

  Future<void> setHighContrast(bool value) =>
      _prefs.setBool(highContrastKey, value);

  bool get quietHoursEnabled => _prefs.getBool(quietHoursEnabledKey) ?? false;

  Future<void> setQuietHoursEnabled(bool value) =>
      _prefs.setBool(quietHoursEnabledKey, value);

  int get quietHoursStart => _prefs.getInt(quietHoursStartKey) ?? 22 * 60;

  int get quietHoursEnd => _prefs.getInt(quietHoursEndKey) ?? 7 * 60;

  Future<void> setQuietHours({required int start, required int end}) async {
    await _prefs.setInt(quietHoursStartKey, start);
    await _prefs.setInt(quietHoursEndKey, end);
  }

  bool get liveAlertSound => _prefs.getBool(liveAlertSoundKey) ?? true;

  Future<void> setLiveAlertSound(bool value) =>
      _prefs.setBool(liveAlertSoundKey, value);

  bool get liveAlertVibration => _prefs.getBool(liveAlertVibrationKey) ?? true;

  Future<void> setLiveAlertVibration(bool value) =>
      _prefs.setBool(liveAlertVibrationKey, value);

  double get chatFontSizeScale => _prefs.getDouble(chatFontSizeScaleKey) ?? 1.0;

  Future<void> setChatFontSizeScale(double value) =>
      _prefs.setDouble(chatFontSizeScaleKey, value);

  String get chatFontFamily =>
      _prefs.getString(chatFontFamilyKey) ?? 'Segoe UI';

  Future<void> setChatFontFamily(String value) =>
      _prefs.setString(chatFontFamilyKey, value);

  bool get chatTimestamps => _prefs.getBool(chatTimestampsKey) ?? false;

  Future<void> setChatTimestamps(bool value) =>
      _prefs.setBool(chatTimestampsKey, value);

  bool get maskLinks => _prefs.getBool(maskLinksKey) ?? false;

  Future<void> setMaskLinks(bool value) => _prefs.setBool(maskLinksKey, value);

  bool get autoAdvanceNext => _prefs.getBool(autoAdvanceNextKey) ?? false;

  Future<void> setAutoAdvanceNext(bool value) =>
      _prefs.setBool(autoAdvanceNextKey, value);

  bool get autoEnterPip => _prefs.getBool(autoEnterPipKey) ?? true;

  Future<void> setAutoEnterPip(bool value) =>
      _prefs.setBool(autoEnterPipKey, value);

  bool get keepScreenOn => _prefs.getBool(keepScreenOnKey) ?? true;

  Future<void> setKeepScreenOn(bool value) =>
      _prefs.setBool(keepScreenOnKey, value);
}
