import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nice_tv/core/theme/nice_tv_theme.dart';
import 'package:nice_tv/core/widgets/nice_empty_state.dart';
import 'package:nice_tv/core/widgets/nice_error_pane.dart';
import 'package:nice_tv/features/home/data/helix_repository.dart';
import 'package:nice_tv/features/notifications/data/notifications_inbox.dart';
import 'package:nice_tv/features/watch/data/player_overlay_controller.dart';
import 'package:nice_tv/features/watch/presentation/mini_player.dart';
import 'package:nice_tv/features/home/data/live_uptime.dart';
import 'package:nice_tv/features/home/data/twitch_clip.dart';
import 'package:nice_tv/features/home/data/twitch_stream.dart';
import 'package:nice_tv/features/home/presentation/autoplay_feed.dart';
import 'package:nice_tv/features/home/presentation/continue_watching_shelf.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';

enum HomeFeedMode { cards, autoplay }

enum HomeBrowseTab { live, clips }

final homeFeedModeProvider =
    NotifierProvider<HomeFeedModeController, HomeFeedMode>(
      HomeFeedModeController.new,
    );

final homeBrowseTabProvider =
    NotifierProvider<HomeBrowseTabController, HomeBrowseTab>(
      HomeBrowseTabController.new,
    );

final homeScrollControllerProvider = Provider<ScrollController>((ref) {
  final controller = ScrollController();
  ref.onDispose(controller.dispose);
  return controller;
});

class HomeFeedModeController extends Notifier<HomeFeedMode> {
  static const _key = 'home_feed_mode';

  @override
  HomeFeedMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    return raw == HomeFeedMode.autoplay.name
        ? HomeFeedMode.autoplay
        : HomeFeedMode.cards;
  }

  Future<void> setMode(HomeFeedMode mode) async {
    await ref.read(sharedPreferencesProvider).setString(_key, mode.name);
    state = mode;
  }

  Future<void> toggle() async {
    await setMode(
      state == HomeFeedMode.cards ? HomeFeedMode.autoplay : HomeFeedMode.cards,
    );
  }
}

class HomeBrowseTabController extends Notifier<HomeBrowseTab> {
  @override
  HomeBrowseTab build() => HomeBrowseTab.live;

  void setTab(HomeBrowseTab tab) => state = tab;
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(popularFeedControllerProvider);
    final clips = ref.watch(clipsFeedControllerProvider);
    final mode = ref.watch(homeFeedModeProvider);
    final tab = ref.watch(homeBrowseTabProvider);
    final category = ref.watch(homeCategoryFilterProvider);
    final theme = Theme.of(context);

    final unread = ref.watch(
      notificationsInboxProvider.select((s) => s.unreadCount),
    );
    final miniVisible = ref.watch(miniPlayerControllerProvider) != null;
    final listBottom = MiniPlayer.contentBottomPadding(miniVisible);

    if (mode == HomeFeedMode.autoplay && tab == HomeBrowseTab.live) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.black45,
          title: const Text('Nice TV'),
          titleTextStyle: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            IconButton(
              tooltip: 'Card feed',
              onPressed: () => ref.read(homeFeedModeProvider.notifier).toggle(),
              icon: const Icon(Icons.view_agenda_outlined),
            ),
            IconButton(
              tooltip: 'Search',
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search),
            ),
            IconButton(
              tooltip: unread > 0
                  ? 'Notifications, $unread unread'
                  : 'Notifications',
              onPressed: () => context.push('/notifications'),
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
            IconButton(
              tooltip: 'History',
              onPressed: () => context.push('/history'),
              icon: const Icon(Icons.history_outlined),
            ),
          ],
        ),
        body: feed.isLoading && feed.streams.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : feed.error != null && feed.streams.isEmpty
            ? NiceErrorPane.fromError(
                error: feed.error!,
                onRetry: () =>
                    ref.read(popularFeedControllerProvider.notifier).refresh(),
              )
            : feed.streams.isEmpty
            ? const NiceEmptyState(
                icon: Icons.live_tv_outlined,
                title: 'No live streams',
                body: 'Pull to refresh or switch back to the card feed.',
              )
            : AutoplayFeed(
                streams: feed.streams,
                onNearEnd: () =>
                    ref.read(popularFeedControllerProvider.notifier).loadMore(),
              ),
      );
    }

    Future<void> onRefresh() async {
      if (tab == HomeBrowseTab.live) {
        await ref.read(popularFeedControllerProvider.notifier).refresh();
      } else {
        await ref.read(clipsFeedControllerProvider.notifier).refresh();
      }
      ref.invalidate(browseCategoriesProvider);
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: CustomScrollView(
          controller: ref.watch(homeScrollControllerProvider),
          slivers: [
            SliverAppBar(
              pinned: true,
              title: const Text(
                'Nice TV',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              actions: [
                IconButton(
                  tooltip: 'Swipe feed',
                  onPressed: () =>
                      ref.read(homeFeedModeProvider.notifier).toggle(),
                  icon: const Icon(Icons.swipe_vertical_outlined),
                ),
                IconButton(
                  tooltip: 'Search',
                  onPressed: () => context.push('/search'),
                  icon: const Icon(Icons.search),
                ),
                IconButton(
                  tooltip: unread > 0
                      ? 'Notifications, $unread unread'
                      : 'Notifications',
                  onPressed: () => context.push('/notifications'),
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                ),
                IconButton(
                  tooltip: 'History',
                  onPressed: () => context.push('/history'),
                  icon: const Icon(Icons.history_outlined),
                ),
              ],
            ),
            if (tab == HomeBrowseTab.live)
              SliverToBoxAdapter(child: ContinueWatchingShelf()),
            const SliverToBoxAdapter(child: _HomeTabBar()),
            const SliverToBoxAdapter(child: _CategoryChips()),
            const SliverToBoxAdapter(child: _DiscoveryFilterBar()),
            if (tab == HomeBrowseTab.live) ...[
              if (feed.isLoading && feed.streams.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (feed.error != null && feed.streams.isEmpty)
                SliverFillRemaining(
                  child: NiceErrorPane.fromError(
                    error: feed.error!,
                    onRetry: () => ref
                        .read(popularFeedControllerProvider.notifier)
                        .refresh(),
                  ),
                )
              else if (feed.streams.isEmpty)
                SliverFillRemaining(
                  child: NiceEmptyState(
                    icon: Icons.live_tv_outlined,
                    title: category == null
                        ? 'No live streams found'
                        : 'No live streams in ${category.name}',
                    body: 'Try another category or clear discovery filters.',
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, listBottom),
                  sliver: SliverList.separated(
                    itemCount:
                        feed.streams.length + (feed.cursor != null ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index >= feed.streams.length) {
                        ref
                            .read(popularFeedControllerProvider.notifier)
                            .loadMore();
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return StreamCard(stream: feed.streams[index]);
                    },
                  ),
                ),
            ] else ...[
              if (clips.isLoading && clips.clips.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (clips.error != null && clips.clips.isEmpty)
                SliverFillRemaining(
                  child: NiceErrorPane.fromError(
                    error: clips.error!,
                    onRetry: () => ref
                        .read(clipsFeedControllerProvider.notifier)
                        .refresh(),
                  ),
                )
              else if (clips.clips.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Text(
                      category == null
                          ? 'No clips found.'
                          : 'No clips in ${category.name}.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, listBottom),
                  sliver: SliverList.separated(
                    itemCount:
                        clips.clips.length +
                        (clips.cursor != null && category != null ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index >= clips.clips.length) {
                        ref
                            .read(clipsFeedControllerProvider.notifier)
                            .loadMore();
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return ClipCard(clip: clips.clips[index]);
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeTabBar extends ConsumerWidget {
  const _HomeTabBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeBrowseTabProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: SegmentedButton<HomeBrowseTab>(
        segments: const [
          ButtonSegment(
            value: HomeBrowseTab.live,
            label: Text('Live'),
            icon: Icon(Icons.live_tv_outlined),
          ),
          ButtonSegment(
            value: HomeBrowseTab.clips,
            label: Text('Clips'),
            icon: Icon(Icons.content_cut),
          ),
        ],
        selected: {tab},
        onSelectionChanged: (set) {
          ref.read(homeBrowseTabProvider.notifier).setTab(set.first);
        },
      ),
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(browseCategoriesProvider);
    final selected = ref.watch(homeCategoryFilterProvider);

    return categories.when(
      // Height 60 fits the 36dp chips + vertical list padding (10+6);
      // 52dp clipped them and threw a ~6px bottom overflow.
      loading: () => const SizedBox(
        height: 60,
        child: Center(child: LinearProgressIndicator()),
      ),
      error: (_, _) => const SizedBox(height: 8),
      data: (list) {
        return SizedBox(
          height: 60,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('All'),
                  selected: selected == null,
                  onSelected: (_) => ref
                      .read(homeCategoryFilterProvider.notifier)
                      .select(null),
                ),
              ),
              for (final category in list)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category.name),
                    selected: selected?.id == category.id,
                    avatar: category.boxArtUrl.isEmpty
                        ? null
                        : CircleAvatar(
                            backgroundImage: CachedNetworkImageProvider(
                              category.sizedBoxArt(width: 52, height: 72),
                            ),
                          ),
                    onSelected: (_) {
                      final notifier = ref.read(
                        homeCategoryFilterProvider.notifier,
                      );
                      if (selected?.id == category.id) {
                        notifier.select(null);
                      } else {
                        notifier.select(category);
                        // Navigate to dedicated category browse screen
                        context.push(
                          '/category/${category.id}?name=${Uri.encodeComponent(category.name)}',
                        );
                      }
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DiscoveryFilterBar extends ConsumerWidget {
  const _DiscoveryFilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      // Scrollable so the three chips never overflow on narrow screens.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FilterChip(
              label: Text(settings.discoveryLanguage?.toUpperCase() ?? 'LANG'),
              onSelected: (_) => _openLanguageSheet(context, ref),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: Text(
                settings.discoveryHideMature ? 'Mature: off' : 'Mature: on',
              ),
              selected: settings.discoveryHideMature,
              onSelected: (_) => ref
                  .read(settingsControllerProvider.notifier)
                  .setDiscoveryHideMature(!settings.discoveryHideMature),
            ),
            const SizedBox(width: 8),
            FilterChip(
              avatar: const Icon(Icons.sort, size: 18),
              label: Text(switch (settings.discoverySortOrder) {
                'viewerCount' => 'Viewers',
                'recentlyStarted' => 'Recent',
                'alphabetical' => 'A-Z',
                _ => 'Sort',
              }),
              onSelected: (_) => _openSortSheet(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLanguageSheet(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final languages = const [
      (null, 'All'),
      ('en', 'English'),
      ('de', 'German'),
      ('fr', 'French'),
      ('es', 'Spanish'),
      ('pt', 'Portuguese'),
      ('ko', 'Korean'),
      ('ja', 'Japanese'),
      ('zh', 'Chinese'),
      ('ru', 'Russian'),
      ('other', 'Other'),
    ];
    final current = settings.discoveryLanguage;
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final (value, label) in languages)
            ListTile(
              title: Text(label),
              trailing: current == value
                  ? Icon(
                      Icons.check,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      ),
    );
    if (selected == null) return;
    if (selected != settings.discoveryLanguage) {
      ref
          .read(settingsControllerProvider.notifier)
          .setDiscoveryLanguage(selected);
    }
  }

  Future<void> _openSortSheet(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final sorts = const [
      ('viewerCount', 'Viewer count'),
      ('recentlyStarted', 'Recently started'),
      ('alphabetical', 'Alphabetical (A-Z)'),
    ];
    final current = settings.discoverySortOrder;
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final (value, label) in sorts)
            ListTile(
              title: Text(label),
              trailing: current == value
                  ? Icon(
                      Icons.check,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      ),
    );
    if (selected == null) return;
    if (selected != settings.discoverySortOrder) {
      ref
          .read(settingsControllerProvider.notifier)
          .setDiscoverySortOrder(selected);
    }
  }
}

String formatViewers(int count) {
  if (count >= 1000000) {
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }
  if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(1)}K';
  }
  return '$count';
}

/// Single TalkBack label for a live stream card (channel, title, game, viewers).
String streamCardSemanticsLabel(TwitchStream stream, {DateTime? now}) {
  final viewers = formatViewers(stream.viewerCount);
  final parts = <String>[
    stream.userName,
    if (stream.title.isNotEmpty) stream.title,
    if (stream.gameName.isNotEmpty) stream.gameName,
    'Live, $viewers viewers',
    formatLiveUptime(stream.startedAt, now: now),
  ];
  return parts.join('. ');
}

/// Watch route for a live stream card (tap and swipe-left).
String streamCardWatchPath(TwitchStream stream) {
  // Empty first pathSegment yields a leading `/`; Uri encodes once.
  return Uri(
    pathSegments: ['', 'watch', stream.userLogin],
    queryParameters: {
      'title': stream.title,
      'userId': stream.userId,
      'gameId': stream.gameId,
    },
  ).toString();
}

/// Profile route for a live stream card (name tap and swipe-right).
String streamCardProfilePath(TwitchStream stream) {
  return Uri(
    pathSegments: ['', 'profile', stream.userLogin],
    queryParameters: {'userId': stream.userId},
  ).toString();
}

/// Watch route for a clip card (tap and swipe-left).
String clipCardWatchPath(TwitchClip clip) {
  return Uri(
    pathSegments: ['', 'clip', clip.id],
    queryParameters: {'title': clip.title, 'login': clip.broadcasterName},
  ).toString();
}

/// Profile route for a clip card (swipe-right).
///
/// Helix clips expose broadcaster id and display name, not login. The profile
/// screen resolves by `userId` first so a display name with spaces still opens.
String clipCardProfilePath(TwitchClip clip) {
  final login = clip.broadcasterName.trim().isEmpty
      ? clip.broadcasterId
      : clip.broadcasterName;
  return Uri(
    pathSegments: ['', 'profile', login],
    queryParameters: {'userId': clip.broadcasterId},
  ).toString();
}

class StreamCard extends StatelessWidget {
  const StreamCard({super.key, required this.stream});

  final TwitchStream stream;

  void _openWatch(BuildContext context) {
    context.push(streamCardWatchPath(stream));
  }

  void _openProfile(BuildContext context) {
    context.push(streamCardProfilePath(stream));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewers = formatViewers(stream.viewerCount);
    final swipeKey = ValueKey('stream-card-swipe-${stream.id}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: streamCardSemanticsLabel(stream),
          // One announcement for the tap target — skip nested LIVE chip noise.
          excludeSemantics: true,
          customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
            const CustomSemanticsAction(label: 'Watch'): () =>
                _openWatch(context),
            const CustomSemanticsAction(label: 'Profile'): () =>
                _openProfile(context),
          },
          child: Dismissible(
            key: swipeKey,
            // Navigate only — never remove the card from the feed.
            confirmDismiss: (direction) async {
              HapticFeedback.lightImpact();
              if (direction == DismissDirection.startToEnd) {
                _openProfile(context);
              } else {
                _openWatch(context);
              }
              return false;
            },
            background: _StreamCardSwipeBackground(
              alignment: Alignment.centerLeft,
              color: theme.colorScheme.primaryContainer,
              icon: Icons.person_outline,
              label: 'Profile',
              foreground: theme.colorScheme.onPrimaryContainer,
            ),
            secondaryBackground: _StreamCardSwipeBackground(
              alignment: Alignment.centerRight,
              color: NiceTvColors.of(context).liveBadge,
              icon: Icons.play_arrow,
              label: 'Watch',
              foreground: NiceTvColors.of(context).onLiveBadge,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openWatch(context),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: stream.sizedThumbnail(),
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          color: theme.colorScheme.surfaceContainerHigh,
                        ),
                        errorWidget: (_, _, _) => Container(
                          color: theme.colorScheme.surfaceContainerHigh,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: _Chip(
                          color: NiceTvColors.of(context).liveBadge,
                          child: Text(
                            'LIVE · $viewers · ${formatLiveUptime(stream.startedAt)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: NiceTvColors.of(context).onLiveBadge,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          stream.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Flexible(
              flex: 3,
              child: Semantics(
                button: true,
                label: '${stream.userName} profile',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => _openProfile(context),
                  child: Text(
                    stream.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            // Second child must also be bounded — an unbounded Text next
            // to Flexible overflows the Row on narrow screens / long names.
            Flexible(
              flex: 4,
              child: Text(
                stream.gameName.isEmpty ? '' : ' · ${stream.gameName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StreamCardSwipeBackground extends StatelessWidget {
  const _StreamCardSwipeBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
    required this.foreground,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ColoredBox(
        color: color,
        child: Align(
          alignment: alignment,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (alignment == Alignment.centerLeft) ...[
                  Icon(icon, color: foreground),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else ...[
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, color: foreground),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Single TalkBack label for a clip card (channel, title, views).
String clipCardSemanticsLabel(TwitchClip clip) {
  final views = formatViewers(clip.viewCount);
  final parts = <String>[
    clip.broadcasterName,
    if (clip.title.isNotEmpty) clip.title,
    'Clip, $views views',
  ];
  return parts.join('. ');
}

class ClipCard extends StatelessWidget {
  const ClipCard({super.key, required this.clip});

  final TwitchClip clip;

  void _openWatch(BuildContext context) {
    context.push(clipCardWatchPath(clip));
  }

  void _openProfile(BuildContext context) {
    context.push(clipCardProfilePath(clip));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final views = formatViewers(clip.viewCount);
    final swipeKey = ValueKey('clip-card-swipe-${clip.id}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: clipCardSemanticsLabel(clip),
          excludeSemantics: true,
          customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
            const CustomSemanticsAction(label: 'Watch'): () =>
                _openWatch(context),
            const CustomSemanticsAction(label: 'Profile'): () =>
                _openProfile(context),
          },
          child: Dismissible(
            key: swipeKey,
            // Navigate only — never remove the card from the feed.
            confirmDismiss: (direction) async {
              HapticFeedback.lightImpact();
              if (direction == DismissDirection.startToEnd) {
                _openProfile(context);
              } else {
                _openWatch(context);
              }
              return false;
            },
            background: _StreamCardSwipeBackground(
              alignment: Alignment.centerLeft,
              color: theme.colorScheme.primaryContainer,
              icon: Icons.person_outline,
              label: 'Profile',
              foreground: theme.colorScheme.onPrimaryContainer,
            ),
            secondaryBackground: _StreamCardSwipeBackground(
              alignment: Alignment.centerRight,
              color: theme.colorScheme.primary,
              icon: Icons.play_arrow,
              label: 'Watch',
              foreground: theme.colorScheme.onPrimary,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openWatch(context),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: clip.sizedThumbnail(),
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          color: theme.colorScheme.surfaceContainerHigh,
                        ),
                        errorWidget: (_, _, _) => Container(
                          color: theme.colorScheme.surfaceContainerHigh,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: _Chip(
                          color: Colors.black87,
                          child: Text(
                            'CLIP · $views',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 10,
                        bottom: 10,
                        child: Icon(
                          Icons.play_circle_fill,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          clip.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          clip.broadcasterName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: child,
      ),
    );
  }
}
