import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nice_tv/core/build_flags.dart';
import 'package:nice_tv/core/storage/app_storage.dart';
import 'package:nice_tv/features/auth/data/auth_repository.dart';
import 'package:nice_tv/features/chat/data/chat_client.dart';
import 'package:nice_tv/features/notifications/data/local_push_service.dart';
import 'package:nice_tv/features/notifications/data/muted_channels_store.dart';
import 'package:nice_tv/features/notifications/data/notifications_inbox.dart';
import 'package:nice_tv/features/settings/data/layout_profile.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';
import 'package:nice_tv/features/settings/data/settings_export.dart';
import 'package:nice_tv/features/settings/presentation/about_section.dart';
import 'package:nice_tv/features/settings/presentation/blocked_users_section.dart';
import 'package:share_plus/share_plus.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final auth = ref.watch(authControllerProvider).value;
    final accounts = ref.watch(savedAccountsProvider);
    final canAdd = ref.watch(authRepositoryProvider).canAddAccount;
    final theme = Theme.of(context);
    final activeUserId = auth?.isLoggedIn == true ? auth?.userId : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text('Account', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (accounts.isEmpty)
            FilledButton.tonal(
              onPressed: () => context.push('/login'),
              child: const Text('Sign in with Twitch'),
            )
          else ...[
            for (final account in accounts)
              _AccountTile(
                account: account,
                isActive: account.userId == activeUserId,
                onSwitch: account.userId == activeUserId
                    ? null
                    : () => ref
                          .read(authControllerProvider.notifier)
                          .switchAccount(account.userId),
                onRemove: account.userId == activeUserId
                    ? null
                    : () => ref
                          .read(authControllerProvider.notifier)
                          .removeAccount(account.userId),
                onSignOut: account.userId == activeUserId
                    ? () => ref.read(authControllerProvider.notifier).logout()
                    : null,
              ),
            if (canAdd)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_add_alt_1_outlined),
                title: const Text('Add account'),
                onTap: () => context.push('/login'),
              ),
          ],
          const SizedBox(height: 24),
          Text('Appearance', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (set) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setThemeMode(set.first);
            },
          ),
          const SizedBox(height: 16),
          Text('Accent', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < accentChoices.length; i++)
                Builder(
                  builder: (context) {
                    final color = accentChoices[i];
                    final label = accentChoiceLabels[i];
                    final selected = settings.accentArgb == color.toARGB32();
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: '$label accent',
                      child: Tooltip(
                        message: label,
                        child: GestureDetector(
                          onTap: () => ref
                              .read(settingsControllerProvider.notifier)
                              .setAccent(color),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? theme.colorScheme.onSurface
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('High contrast'),
            subtitle: const Text('Stronger color contrast for accessibility'),
            value: settings.highContrast,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setHighContrast(value);
            },
          ),
          const SizedBox(height: 24),
          Text('Chat', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text('Density', style: theme.textTheme.titleSmall),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Compact')),
              ButtonSegment(value: 1, label: Text('Default')),
              ButtonSegment(value: 2, label: Text('Spacious')),
            ],
            selected: {settings.chatDensity},
            onSelectionChanged: (set) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setChatDensity(set.first);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Chat timestamps'),
            subtitle: const Text('Show timestamp next to each message'),
            value: settings.chatTimestamps,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setChatTimestamps(value);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mask links'),
            subtitle: const Text('Hide raw URLs in chat messages'),
            value: settings.maskLinks,
            onChanged: (value) {
              ref.read(settingsControllerProvider.notifier).setMaskLinks(value);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Chat font size scale'),
            subtitle: const Text('Scale factor for chat message text size'),
            // Constrain trailing width — an unbounded Slider/Dropdown in
            // ListTile.trailing throws "Trailing widget consumes the entire
            // tile width" and cascades into RenderBox not-laid-out crashes.
            trailing: SizedBox(
              width: 160,
              child: Slider(
                value: settings.chatFontSizeScale,
                min: 0.5,
                max: 2.0,
                divisions: 15,
                label: settings.chatFontSizeScale
                    .roundToDouble()
                    .toStringAsFixed(1),
                onChanged: (value) {
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setChatFontSizeScale(value);
                },
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Chat font family'),
            subtitle: const Text('Font family for chat messages'),
            trailing: SizedBox(
              width: 140,
              child: DropdownButton<String>(
                value: settings.chatFontFamily,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'Segoe UI', child: Text('Segoe UI')),
                  DropdownMenuItem(value: 'Roboto', child: Text('Roboto')),
                  DropdownMenuItem(
                    value: 'Noto Sans',
                    child: Text('Noto Sans'),
                  ),
                  DropdownMenuItem(value: 'System', child: Text('System')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setChatFontFamily(value);
                },
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) {
                    return AlertDialog(
                      title: const Text('Clear chat history?'),
                      content: const Text(
                        'This deletes saved chat messages for every channel '
                        'on this device.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          child: const Text('Clear'),
                        ),
                      ],
                    );
                  },
                );
                if (confirmed != true) return;
                await ref
                    .read(chatControllerProvider.notifier)
                    .clearAllSavedHistory();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chat history cleared')),
                );
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear chat history'),
            ),
          ),
          const SizedBox(height: 8),
          if (AppSettings.canModerateChat(auth)) ...[
            const SizedBox(height: 16),
            const BlockedUsersSection(),
          ],
          const SizedBox(height: 24),
          Text('Stream', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-advance'),
            subtitle: const Text(
              'When a stream or VOD ends, open the next similar stream or archive',
            ),
            value: settings.autoAdvanceNext,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setAutoAdvanceNext(value);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-enter Picture-in-Picture'),
            subtitle: const Text(
              'When leaving a live Watch screen, enter system PiP if supported',
            ),
            value: settings.autoEnterPip,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setAutoEnterPip(value);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Keep screen on while watching'),
            subtitle: const Text(
              'Prevent the screen from sleeping on the Watch screen',
            ),
            value: settings.keepScreenOn,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setKeepScreenOn(value);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Default quality'),
            subtitle: Text(settings.videoQuality),
            trailing: SizedBox(
              width: 120,
              child: DropdownButton<String>(
                value: settings.videoQuality,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'auto', child: Text('Auto')),
                  DropdownMenuItem(value: '160p', child: Text('160p')),
                  DropdownMenuItem(value: '360p', child: Text('360p')),
                  DropdownMenuItem(value: '480p', child: Text('480p')),
                  DropdownMenuItem(value: '720p', child: Text('720p')),
                  DropdownMenuItem(value: '1080p', child: Text('1080p')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setVideoQuality(value);
                },
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Default volume'),
            subtitle: Text('${(settings.videoVolume * 100).round()}%'),
            trailing: SizedBox(
              width: 160,
              child: Slider(
                value: settings.videoVolume.clamp(0.0, 1.0),
                min: 0,
                max: 1,
                divisions: 20,
                label: '${(settings.videoVolume * 100).round()}%',
                onChanged: (value) {
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setVideoVolume(value);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Discovery', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Language'),
            subtitle: Text(
              settings.discoveryLanguage?.toUpperCase() ?? 'All languages',
            ),
            trailing: SizedBox(
              width: 140,
              child: DropdownButton<String?>(
                value: settings.discoveryLanguage,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'de', child: Text('German')),
                  DropdownMenuItem(value: 'fr', child: Text('French')),
                  DropdownMenuItem(value: 'es', child: Text('Spanish')),
                  DropdownMenuItem(value: 'pt', child: Text('Portuguese')),
                  DropdownMenuItem(value: 'ko', child: Text('Korean')),
                  DropdownMenuItem(value: 'ja', child: Text('Japanese')),
                  DropdownMenuItem(value: 'zh', child: Text('Chinese')),
                  DropdownMenuItem(value: 'ru', child: Text('Russian')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value == settings.discoveryLanguage) return;
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setDiscoveryLanguage(value);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hide mature content'),
            subtitle: const Text('Filter out streams marked as mature'),
            value: settings.discoveryHideMature,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setDiscoveryHideMature(value);
            },
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sort by'),
            subtitle: Text(switch (settings.discoverySortOrder) {
              'viewerCount' => 'Viewer count',
              'recentlyStarted' => 'Recently started',
              'alphabetical' => 'Alphabetical (A-Z)',
              _ => settings.discoverySortOrder,
            }),
            trailing: SizedBox(
              width: 120,
              child: DropdownButton<String>(
                value: settings.discoverySortOrder,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: 'viewerCount',
                    child: Text('Viewers'),
                  ),
                  DropdownMenuItem(
                    value: 'recentlyStarted',
                    child: Text('Recent'),
                  ),
                  DropdownMenuItem(value: 'alphabetical', child: Text('A-Z')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  ref
                      .read(settingsControllerProvider.notifier)
                      .setDiscoverySortOrder(value);
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Notifications', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Do Not Disturb'),
            subtitle: const Text(
              'Silence live-alert notifications during quiet hours',
            ),
            value: settings.quietHoursEnabled,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setQuietHoursEnabled(value);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Alert sound'),
            subtitle: const Text(
              'Play sound when a followed channel goes live',
            ),
            value: settings.liveAlertSound,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setLiveAlertSound(value);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Alert vibration'),
            subtitle: const Text('Vibrate for live alerts (Android)'),
            value: settings.liveAlertVibration,
            onChanged: (value) {
              ref
                  .read(settingsControllerProvider.notifier)
                  .setLiveAlertVibration(value);
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final push = ref.read(localPushServiceProvider);
                final allowed = await push.ensurePermission();
                if (!allowed) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Notification permission is required to send a test alert',
                      ),
                    ),
                  );
                  return;
                }
                await push.showWentLive(
                  LiveNotificationItem(
                    id: 'nice-tv-test-alert',
                    userId: '0',
                    userLogin: 'nice_tv',
                    userName: 'Nice TV',
                    title: 'Test live alert',
                    gameName: 'Nice TV',
                    wentLiveAt: DateTime.now(),
                  ),
                  playSound: settings.liveAlertSound,
                  enableVibration: settings.liveAlertVibration,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Test alert sent')),
                );
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Send test alert'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Quiet hours start'),
                  subtitle: Text(_formatTime(settings.quietHoursStart)),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                        DateTime(
                          2026,
                          1,
                          1,
                          settings.quietHoursStart ~/ 60,
                          settings.quietHoursStart % 60,
                        ),
                      ),
                    );
                    if (picked == null) return;
                    await ref
                        .read(settingsControllerProvider.notifier)
                        .setQuietHours(
                          start: picked.hour * 60 + picked.minute,
                          end: settings.quietHoursEnd,
                        );
                  },
                ),
              ),
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Quiet hours end'),
                  subtitle: Text(_formatTime(settings.quietHoursEnd)),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                        DateTime(
                          2026,
                          1,
                          1,
                          settings.quietHoursEnd ~/ 60,
                          settings.quietHoursEnd % 60,
                        ),
                      ),
                    );
                    if (picked == null) return;
                    await ref
                        .read(settingsControllerProvider.notifier)
                        .setQuietHours(
                          start: settings.quietHoursStart,
                          end: picked.hour * 60 + picked.minute,
                        );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Consumer(
            builder: (context, ref, _) {
              final muted = ref.watch(mutedChannelsControllerProvider);
              if (muted.isEmpty) {
                return Text(
                  'No muted channels. Mute a channel from its live-alert row.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: muted.map((login) {
                  return InputChip(
                    label: Text(login),
                    onDeleted: () => ref
                        .read(mutedChannelsControllerProvider.notifier)
                        .unmute(login),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 8),
          Text('Player backend', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (BuildFlags.embedOnly)
            Text(
              'This build ships the Twitch embed player only '
              '(native HLS / libmpv omitted for store size limits).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else ...[
            Consumer(
              builder: (context, ref, _) {
                final backend = ref.watch(playerBackendControllerProvider);
                return SegmentedButton<PlayerBackend>(
                  segments: const [
                    ButtonSegment(
                      value: PlayerBackend.embed,
                      label: Text('Embed'),
                      icon: Icon(Icons.web_asset),
                    ),
                    ButtonSegment(
                      value: PlayerBackend.nativeHls,
                      label: Text('Native HLS'),
                      icon: Icon(Icons.play_circle_outline),
                    ),
                  ],
                  selected: {backend},
                  onSelectionChanged: (set) {
                    ref
                        .read(playerBackendControllerProvider.notifier)
                        .setBackend(set.first);
                  },
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Native HLS is experimental (GQL/Usher). '
              'Per-streamer layout profiles are edited from the watch screen customize button.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text('Backup', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final payload = buildExportPayload(
                      ref.read(settingsControllerProvider),
                    );
                    await Clipboard.setData(ClipboardData(text: payload));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Settings copied to clipboard'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Export'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final payload = buildExportPayload(
                      ref.read(settingsControllerProvider),
                    );
                    await SharePlus.instance.share(ShareParams(text: payload));
                  },
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    final text = data?.text;
                    final restored = text == null
                        ? null
                        : parseExportPayload(text);
                    if (restored == null) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Clipboard does not contain a valid Nice TV export',
                          ),
                        ),
                      );
                      return;
                    }
                    await ref
                        .read(settingsControllerProvider.notifier)
                        .applySettings(restored);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Settings imported')),
                    );
                  },
                  icon: const Icon(Icons.paste_outlined),
                  label: const Text('Import'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Export copies your settings as JSON to the clipboard. '
            'Share opens the system share sheet with the same JSON. '
            'Import reads a JSON payload from the clipboard and applies it.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) {
                  return AlertDialog(
                    title: const Text('Reset settings?'),
                    content: const Text(
                      'This restores theme, chat, playback, and notification '
                      'settings to their defaults. Accounts, watch history, '
                      'and layout profiles are not changed.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: const Text('Reset'),
                      ),
                    ],
                  );
                },
              );
              if (confirmed != true) return;
              await ref
                  .read(settingsControllerProvider.notifier)
                  .applySettings(AppSettings.defaults);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings reset to defaults')),
              );
            },
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset settings'),
          ),
          const SizedBox(height: 24),
          const AboutSection(),
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.account,
    required this.isActive,
    this.onSwitch,
    this.onRemove,
    this.onSignOut,
  });

  final StoredTwitchAccount account;
  final bool isActive;
  final VoidCallback? onSwitch;
  final VoidCallback? onRemove;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        isActive ? Icons.account_circle : Icons.account_circle_outlined,
        color: isActive ? theme.colorScheme.primary : null,
      ),
      title: Text(account.login),
      subtitle: Text(isActive ? 'Active' : 'Saved'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onSwitch != null)
            TextButton(onPressed: onSwitch, child: const Text('Switch')),
          if (onSignOut != null)
            TextButton(onPressed: onSignOut, child: const Text('Sign out')),
          if (onRemove != null)
            IconButton(
              tooltip: 'Remove saved account',
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
    );
  }
}

String _formatTime(int minutesSinceMidnight) {
  final h = minutesSinceMidnight ~/ 60;
  final m = minutesSinceMidnight % 60;
  final hour12 = h % 12 == 0 ? 12 : h % 12;
  final ampm = h < 12 ? 'AM' : 'PM';
  return '$hour12:${m.toString().padLeft(2, '0')} $ampm';
}
