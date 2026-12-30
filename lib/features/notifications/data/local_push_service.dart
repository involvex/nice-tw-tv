import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nice_tv/features/notifications/data/notification_deep_link.dart';
import 'package:nice_tv/features/notifications/data/notifications_inbox.dart';

/// Android channel id keyed by sound/vibration so toggles take effect after
/// the first notification (channel sound/vibration is immutable once created).
String liveAlertChannelId({
  required bool playSound,
  required bool enableVibration,
}) {
  return 'live_alerts_s${playSound ? 1 : 0}_v${enableVibration ? 1 : 0}';
}

/// Local OS notifications for live alerts (works without Firebase).
/// Remote FCM delivery is handled by the token-proxy worker when configured.
class LocalPushService {
  LocalPushService({this.onNotificationTap});

  /// Called when the user taps a notification (foreground or background).
  final void Function(String? payload)? onNotificationTap;

  final _plugin = FlutterLocalNotificationsPlugin();
  var _ready = false;
  var _launchDetailsConsumed = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: _onResponse,
      );
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      _ready = true;
    } on Object {
      // Missing plugin binding in tests / unsupported hosts.
      _ready = false;
    }
  }

  /// Requests notification permission if needed and reports whether alerts can show.
  Future<bool> ensurePermission() async {
    await init();
    if (!_ready) return false;
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        final enabled = await androidPlugin.areNotificationsEnabled();
        if (enabled == false) {
          await androidPlugin.requestNotificationsPermission();
          return await androidPlugin.areNotificationsEnabled() ?? false;
        }
        return enabled ?? true;
      }
      final iosPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosPlugin != null) {
        final granted = await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } on Object {
      return false;
    }
  }

  void _onResponse(NotificationResponse response) {
    onNotificationTap?.call(response.payload);
  }

  /// Returns the payload that launched the app from a killed state, once.
  Future<String?> consumeLaunchPayload() async {
    if (_launchDetailsConsumed) return null;
    _launchDetailsConsumed = true;
    try {
      await init();
      if (!_ready) return null;
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp != true) return null;
      return details?.notificationResponse?.payload;
    } on Object {
      return null;
    }
  }

  Future<void> showWentLive(
    LiveNotificationItem item, {
    bool playSound = true,
    bool enableVibration = true,
  }) async {
    await init();
    if (!_ready) return;
    final channelId = liveAlertChannelId(
      playSound: playSound,
      enableVibration: enableVibration,
    );
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          'Live alerts',
          description: 'Followed channels going live',
          importance: Importance.high,
          playSound: playSound,
          enableVibration: enableVibration,
        ),
      );
      await _plugin.show(
        id: item.userId.hashCode,
        title: '${item.userName} is live',
        body: item.title.isEmpty ? 'Started streaming' : item.title,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            'Live alerts',
            channelDescription: 'Followed channels going live',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.social,
            playSound: playSound,
            enableVibration: enableVibration,
          ),
          iOS: DarwinNotificationDetails(presentSound: playSound),
        ),
        payload: 'watch:${item.userLogin}:${item.userId}',
      );
    } on Object {
      // Ignore notification delivery failures.
    }
  }
}

final localPushServiceProvider = Provider<LocalPushService>((ref) {
  return LocalPushService(
    onNotificationTap: (payload) {
      ref.read(notificationDeepLinkProvider.notifier).offerPayload(payload);
    },
  );
});
