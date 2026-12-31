import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nice_tv/core/build_flags.dart';
import 'package:nice_tv/core/routing/app_router.dart';
import 'package:nice_tv/features/chat/presentation/chat_panel.dart';
import 'package:nice_tv/features/history/data/history_controller.dart';
import 'package:nice_tv/features/history/data/history_entry.dart';
import 'package:nice_tv/features/profile/data/follow_controller.dart';
import 'package:nice_tv/features/settings/data/layout_profile.dart';
import 'package:nice_tv/features/settings/data/settings_controller.dart';
import 'package:nice_tv/features/vod/data/vod_progress_store.dart';
import 'package:nice_tv/features/home/data/helix_repository.dart';
import 'package:nice_tv/features/home/data/twitch_stream.dart';
import 'package:nice_tv/features/vod/data/twitch_vod.dart';
import 'package:nice_tv/features/watch/data/playback_handoff.dart';
import 'package:nice_tv/features/watch/data/pip_service.dart';
import 'package:nice_tv/features/watch/data/mini_player_player_provider.dart';
import 'package:nice_tv/features/watch/data/player_overlay_controller.dart';
import 'package:nice_tv/features/watch/data/sleep_timer.dart';
import 'package:nice_tv/features/watch/data/watch_orientation.dart';
import 'package:nice_tv/features/watch/presentation/native_hls_player.dart';
import 'package:nice_tv/features/watch/presentation/playback_handoff_overlay.dart';
import 'package:nice_tv/features/watch/presentation/sleep_timer_overlay.dart';
import 'package:nice_tv/features/watch/presentation/twitch_embed_player.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class WatchScreen extends ConsumerStatefulWidget {
  const WatchScreen({
    super.key,
    required this.channelLogin,
    this.title,
    this.broadcasterId,
    this.vodId,
    this.clipId,
    this.thumbnailUrl,
    this.gameId,
    this.fromPip = false,
  });

  final String channelLogin;
  final String? title;
  final String? broadcasterId;
  final String? vodId;
  final String? clipId;
  final String? thumbnailUrl;
  final String? gameId;
  final bool fromPip;

  @override
  ConsumerState<WatchScreen> createState() => _WatchScreenState();
}

class _WatchScreenState extends ConsumerState<WatchScreen>
    with RouteAware, WidgetsBindingObserver {
  final _embedKey = GlobalKey<TwitchEmbedPlayerState>();
  final _nativeKey = GlobalKey<NativeHlsPlayerState>();
  var _qualities = <String>['auto'];
  String? _activeQuality;
  var _pipSupported = false;
  var _forceEmbedFallback = false;
  var _inPipMode = false;
  static const _pipHeightThreshold = 200.0;
  static const _pipWidthThreshold = 500.0;
  bool _fullscreenMode = false;
  Timer? _historyTimer;
  Timer? _positionTimer;
  Duration? _resumePosition;
  bool _miniplayerCollapsed = false;
  bool _routeSubscribed = false;
  bool _uiHidden = false;
  Timer? _uiHideTimer;
  bool _handoffVisible = false;
  bool _handoffLoading = false;
  bool _handoffTriggered = false;
  List<TwitchStream> _handoffStreams = const [];
  TwitchVod? _handoffVod;
  var _orientationLock = WatchOrientationLock.auto;
  late final SleepTimerController _sleepTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_routeSubscribed) {
      final route = ModalRoute.of(context);
      if (route is PageRoute) {
        routeObserver.subscribe(this, route);
        _routeSubscribed = true;
      }
    }
    final stream = ref.read(miniPlayerControllerProvider);
    if (stream != null &&
        stream.channelLogin == widget.channelLogin &&
        stream.vodId == widget.vodId &&
        stream.clipId == widget.clipId) {
      // Defer to avoid "Tried to modify a provider while the widget tree was building"
      Future.microtask(() {
        if (mounted) {
          ref.read(miniPlayerControllerProvider.notifier).close();
        }
      });
    }
  }

  @override
  void didPushNext() {
    // RouteObserver callbacks fire during Navigator build/flush — never
    // mutate providers synchronously here (throws "Tried to modify a
    // provider while the widget tree was building").
    _updateAutoPip(enabled: false);
    Future.microtask(() {
      if (mounted) _collapseToMiniplayer();
    });
  }

  @override
  void didPopNext() {
    _updateAutoPip(enabled: _isLiveWatch);
  }

  @override
  void didPop() {
    _updateAutoPip(enabled: false);
    Future.microtask(() {
      if (mounted) _collapseToMiniplayer();
    });
  }

  Future<void> _collapseToMiniplayer() async {
    if (_miniplayerCollapsed) return;
    if (!mounted) return;
    _miniplayerCollapsed = true;
    final isClip = widget.clipId != null;
    final profile = ref
        .read(layoutProfilesControllerProvider.notifier)
        .forChannel(widget.channelLogin);
    final globalBackend = ref.read(playerBackendControllerProvider);
    final preferredBackend = profile.playerBackend ?? globalBackend;
    final useNative =
        !BuildFlags.embedOnly &&
        !isClip &&
        preferredBackend == PlayerBackend.nativeHls &&
        !_forceEmbedFallback;
    Duration? position;
    if (useNative) {
      position = _nativeKey.currentState?.currentPosition;
    } else {
      position = await _embedKey.currentState?.getCurrentPosition();
    }
    // The await above can land back inside a build/flush — re-check.
    if (!mounted) return;
    ref
        .read(miniPlayerControllerProvider.notifier)
        .start(
          ActiveStream(
            channelLogin: widget.channelLogin,
            title: widget.title,
            broadcasterId: widget.broadcasterId,
            vodId: widget.vodId,
            clipId: widget.clipId,
            backend: preferredBackend,
            forceEmbedFallback: _forceEmbedFallback,
            initialQuality:
                _activeQuality ??
                profile.preferredQuality ??
                ref.read(settingsControllerProvider).videoQuality,
            initialMuted: ref.read(settingsControllerProvider).videoMuted,
            initialVolume: ref.read(settingsControllerProvider).videoVolume,
            resumePosition: position,
            initialPlaybackSpeed: ref
                .read(settingsControllerProvider)
                .playbackSpeed,
          ),
        );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // When opened from PiP tap, start with UI hidden for clean viewing.
    // Tap anywhere to reveal; UI auto-hides after 3s of inactivity.
    if (widget.fromPip) {
      _uiHidden = true;
    }
    // ignore: discarded_futures
    PipService.isSupported().then((value) {
      if (mounted) setState(() => _pipSupported = value);
    });
    _updateAutoPip(enabled: _isLiveWatch);
    if (widget.vodId != null) {
      SharedPreferences.getInstance().then((prefs) {
        final store = VodProgressStore(prefs);
        final pos = store.readPosition(widget.vodId!);
        if (pos == null) return;
        _resumePosition = pos;
        if (mounted) setState(() {});
      });
      _saveVodMetadata();
    }
    _scheduleHistory();
    _schedulePositionSave();
    _sleepTimer = SleepTimerController(
      onTick: () {
        if (mounted) setState(() {});
      },
      onExpire: () {
        // ignore: discarded_futures
        _onSleepTimerExpired();
      },
    );
    // ignore: discarded_futures
    applyWatchOrientation(_orientationLock);
    _applyKeepScreenOn(ref.read(settingsControllerProvider).keepScreenOn);
  }

  void _applyKeepScreenOn(bool enabled) {
    // ignore: discarded_futures
    enabled ? WakelockPlus.enable() : WakelockPlus.disable();
  }

  Future<void> _cycleOrientationLock() async {
    final next = _orientationLock.next;
    setState(() => _orientationLock = next);
    await applyWatchOrientation(next);
  }

  bool get _isLiveWatch => widget.vodId == null && widget.clipId == null;

  void _updateAutoPip({required bool enabled}) {
    final autoEnter = ref.read(settingsControllerProvider).autoEnterPip;
    if (!_isLiveWatch || !autoEnter) {
      // ignore: discarded_futures
      PipService.setAutoEnter(false);
      return;
    }
    // ignore: discarded_futures
    PipService.setAutoEnter(enabled);
  }

  @override
  void dispose() {
    _updateAutoPip(enabled: false);
    // ignore: discarded_futures
    restoreWatchOrientation();
    WidgetsBinding.instance.removeObserver(this);
    routeObserver.unsubscribe(this);
    _historyTimer?.cancel();
    _positionTimer?.cancel();
    _uiHideTimer?.cancel();
    _sleepTimer.dispose();
    // ignore: discarded_futures
    WakelockPlus.disable();
    super.dispose();
  }

  bool get _useNativePlayer {
    final isClip = widget.clipId != null;
    final profile = ref
        .read(layoutProfilesControllerProvider.notifier)
        .forChannel(widget.channelLogin);
    final globalBackend = ref.read(playerBackendControllerProvider);
    final preferredBackend = profile.playerBackend ?? globalBackend;
    return !BuildFlags.embedOnly &&
        !isClip &&
        preferredBackend == PlayerBackend.nativeHls &&
        !_forceEmbedFallback;
  }

  Future<void> _pausePlayback() async {
    if (_useNativePlayer) {
      await _nativeKey.currentState?.pause();
    } else {
      await _embedKey.currentState?.pause();
    }
  }

  Future<void> _onSleepTimerExpired() async {
    if (!mounted) return;
    if (widget.clipId != null) {
      if (context.canPop()) {
        context.pop();
      }
      return;
    }
    await _pausePlayback();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Sleep timer ended')));
  }

  Future<void> _pickSleepTimer() async {
    final selected = await showModalBottomSheet<SleepTimerChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(title: Text('Sleep timer')),
              for (final choice in SleepTimerChoice.values)
                ListTile(
                  title: Text(choice.label),
                  trailing: _sleepTimer.choice == choice
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(context, choice),
                ),
            ],
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    if (selected == SleepTimerChoice.off) {
      _sleepTimer.cancel();
    } else {
      _sleepTimer.start(selected);
    }
    setState(() {});
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    // Detect PiP mode: prefer platform-level detection. Fall back to a size
    // heuristic that requires BOTH dimensions to be small — this prevents
    // false positives in landscape mode where height is small but width is
    // large.
    PipService.isInPipMode().then((platformPip) {
      if (!mounted) return;
      final heightBasedPip =
          height < _pipHeightThreshold && width < _pipWidthThreshold;
      final inPip = platformPip || heightBasedPip;
      if (inPip != _inPipMode) {
        _inPipMode = inPip;
        if (inPip) {
          // Hide all UI in PiP mode to prevent overflow.
          _uiHidden = true;
          _uiHideTimer?.cancel();
          _uiHideTimer = null;
        } else {
          // Restore UI when exiting PiP mode (unless user toggled
          // fullscreen mode manually).
          if (!_fullscreenMode) {
            _uiHidden = false;
          }
        }
        setState(() {});
      }
    });
  }

  Future<void> _saveVodMetadata() async {
    if (widget.vodId == null) return;
    final store = ref.read(vodProgressStoreProvider);
    final existing = store.readEntry(widget.vodId!);
    if (existing != null &&
        existing.title.isNotEmpty &&
        existing.thumbnailUrl.isNotEmpty) {
      return;
    }
    await store.saveProgress(
      VodProgressEntry(
        vodId: widget.vodId!,
        position: Duration.zero,
        title: widget.title ?? '',
        userName: widget.channelLogin,
        userLogin: widget.channelLogin,
        thumbnailUrl: widget.thumbnailUrl ?? '',
        duration: Duration.zero,
      ),
    );
  }

  void _schedulePositionSave() {
    if (widget.vodId == null) return;
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (!mounted) return;
      final isClip = widget.clipId != null;
      final profile = ref
          .read(layoutProfilesControllerProvider.notifier)
          .forChannel(widget.channelLogin);
      final globalBackend = ref.read(playerBackendControllerProvider);
      final preferredBackend = profile.playerBackend ?? globalBackend;
      final useNative =
          !BuildFlags.embedOnly &&
          !isClip &&
          preferredBackend == PlayerBackend.nativeHls &&
          !_forceEmbedFallback;
      Duration? position;
      if (useNative) {
        position = _nativeKey.currentState?.currentPosition;
      } else {
        position = await _embedKey.currentState?.getCurrentPosition();
      }
      if (position == null) return;
      final vodId = widget.vodId!;
      final store = ref.read(vodProgressStoreProvider);
      final existing = store.readEntry(vodId);
      final duration = useNative
          ? _nativeKey.currentState?.player.state.duration
          : null;
      if (duration != null &&
          duration != Duration.zero &&
          position > duration - const Duration(seconds: 10)) {
        await store.clear(vodId);
      } else if (existing == null || position > existing.position) {
        await store.saveProgress(
          VodProgressEntry(
            vodId: vodId,
            position: position,
            title: existing?.title ?? widget.title ?? '',
            userName: existing?.userName ?? widget.channelLogin,
            userLogin: existing?.userLogin ?? widget.channelLogin,
            thumbnailUrl: existing?.thumbnailUrl ?? widget.thumbnailUrl ?? '',
            duration: duration ?? existing?.duration ?? Duration.zero,
          ),
        );
      }
    });
  }

  void _scheduleHistory() {
    _historyTimer?.cancel();
    _historyTimer = Timer(const Duration(seconds: 15), () {
      if (!mounted) return;
      final title = widget.title;
      if (title == null || title.isEmpty) return;
      final thumbnail = widget.clipId != null
          ? 'https://static-cdn.jtvnw.net/previews-ttv/live_user_${widget.channelLogin}-440x248.jpg'
          : widget.broadcasterId != null
          ? 'https://static-cdn.jtvnw.net/previews-ttv/live_user_${widget.channelLogin}-440x248.jpg'
          : '';
      final entry = HistoryEntry(
        userLogin: widget.channelLogin,
        userName: widget.channelLogin,
        title: title,
        gameName: null,
        thumbnailUrl: thumbnail,
        watchedAt: DateTime.now(),
        streamId: widget.broadcasterId,
      );
      ref.read(historyControllerProvider.notifier).addEntry(entry);
    });
  }

  StreamerLayoutProfile get _profile => ref
      .read(layoutProfilesControllerProvider.notifier)
      .forChannel(widget.channelLogin);

  String get _quality {
    return _profile.preferredQuality ??
        ref.read(settingsControllerProvider).videoQuality;
  }

  Future<void> _setQuality(String quality) async {
    setState(() => _activeQuality = quality);
    final profile = _profile.copyWith(preferredQuality: quality);
    await ref
        .read(layoutProfilesControllerProvider.notifier)
        .save(widget.channelLogin, profile);
    await ref
        .read(settingsControllerProvider.notifier)
        .setVideoQuality(quality);
    await _embedKey.currentState?.setQuality(quality);
    await _nativeKey.currentState?.setQuality(quality);
  }

  Future<void> _toggleMute() async {
    final settings = ref.read(settingsControllerProvider);
    final nextMuted = !settings.videoMuted;
    await ref
        .read(settingsControllerProvider.notifier)
        .setVideoMuted(nextMuted);
    final profile = ref
        .read(layoutProfilesControllerProvider.notifier)
        .forChannel(widget.channelLogin);
    final isClip = widget.clipId != null;
    final globalBackend = ref.read(playerBackendControllerProvider);
    final preferredBackend = profile.playerBackend ?? globalBackend;
    final useNative =
        !BuildFlags.embedOnly &&
        !isClip &&
        preferredBackend == PlayerBackend.nativeHls &&
        !_forceEmbedFallback;
    if (useNative) {
      await _nativeKey.currentState?.setMuted(nextMuted);
    } else {
      await _embedKey.currentState?.setMuted(nextMuted);
    }
    setState(() {});
  }

  Future<void> _saveProfile(StreamerLayoutProfile profile) async {
    await ref
        .read(layoutProfilesControllerProvider.notifier)
        .save(widget.channelLogin, profile);
  }

  void _onPlayerEvent(TwitchPlayerEvent event) {
    debugPrint(
      'WatchScreen: _onPlayerEvent - type: ${event.type}, quality: ${event.quality}, qualities: ${event.qualities}, message: ${event.message}',
    );
    if (event.qualities.isNotEmpty) {
      setState(() {
        _qualities = {
          'auto',
          ...event.qualities.where((q) => q.isNotEmpty && q != 'Auto'),
        }.toList();
      });
    }
    if (event.quality != null && event.quality!.isNotEmpty) {
      setState(() => _activeQuality = event.quality);
    }
    if (event.type == 'ended' || event.type == 'offline') {
      _sleepTimer.notifyPlaybackEnded();
      _onPlaybackEnded();
    }
  }

  void _onNativeFailed(Object error) {
    debugPrint('WatchScreen: _onNativeFailed - error: $error');
    if (!mounted || _forceEmbedFallback) return;
    setState(() => _forceEmbedFallback = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Native HLS failed — switched to embed player'),
      ),
    );
  }

  Future<void> _onPlaybackEnded() async {
    _sleepTimer.notifyPlaybackEnded();
    if (_handoffTriggered || widget.clipId != null) return;
    _handoffTriggered = true;
    if (!mounted) return;
    setState(() {
      _handoffVisible = true;
      _handoffLoading = true;
      _handoffStreams = const [];
      _handoffVod = null;
    });

    final helix = ref.read(helixRepositoryProvider);
    final autoAdvance = ref.read(settingsControllerProvider).autoAdvanceNext;
    try {
      if (widget.vodId != null) {
        final next = await resolveNextArchiveHandoff(
          helix,
          currentVodId: widget.vodId!,
          broadcasterId: widget.broadcasterId,
          channelLogin: widget.channelLogin,
        );
        if (!mounted) return;
        if (autoAdvance && next != null) {
          _openHandoffVod(next);
          return;
        }
        setState(() {
          _handoffVod = next;
          _handoffLoading = false;
        });
        return;
      }

      final similar = await resolveSimilarLiveHandoff(
        helix,
        broadcasterId: widget.broadcasterId,
        channelLogin: widget.channelLogin,
        gameId: widget.gameId,
      );
      if (!mounted) return;
      if (autoAdvance && similar.isNotEmpty) {
        _openHandoffStream(similar.first);
        return;
      }
      setState(() {
        _handoffStreams = similar;
        _handoffLoading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _handoffLoading = false);
    }
  }

  void _openHandoffStream(TwitchStream stream) {
    final uri = Uri(
      path: '/watch/${stream.userLogin}',
      queryParameters: {
        'title': stream.title,
        'userId': stream.userId,
        'gameId': stream.gameId,
      },
    );
    context.go(uri.toString());
  }

  void _openHandoffVod(TwitchVod vod) {
    final uri = Uri(
      path: '/vod/${vod.id}',
      queryParameters: {
        'title': vod.title,
        'login': vod.userLogin,
        'userId': vod.userId,
        'thumbnailUrl': vod.thumbnailUrl,
      },
    );
    context.go(uri.toString());
  }

  Future<void> _openLayoutSheet() async {
    final profile = ref
        .read(layoutProfilesControllerProvider.notifier)
        .forChannel(widget.channelLogin);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        var draft = profile;
        return StatefulBuilder(
          builder: (context, setModal) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Layout for ${widget.channelLogin}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Chat placement',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ChatPlacement>(
                    segments: const [
                      ButtonSegment(
                        value: ChatPlacement.bottom,
                        label: Text('Bottom'),
                        icon: Icon(Icons.vertical_align_bottom),
                      ),
                      ButtonSegment(
                        value: ChatPlacement.side,
                        label: Text('Side'),
                        icon: Icon(Icons.view_sidebar_outlined),
                      ),
                      ButtonSegment(
                        value: ChatPlacement.hidden,
                        label: Text('Hidden'),
                        icon: Icon(Icons.visibility_off_outlined),
                      ),
                    ],
                    selected: {draft.chatPlacement},
                    onSelectionChanged: (set) {
                      setModal(() {
                        draft = draft.copyWith(chatPlacement: set.first);
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Chat density'),
                    trailing: DropdownButton<int>(
                      value: draft.chatDensity ?? -1,
                      items: const [
                        DropdownMenuItem(value: -1, child: Text('Global')),
                        DropdownMenuItem(value: 0, child: Text('Compact')),
                        DropdownMenuItem(value: 1, child: Text('Default')),
                        DropdownMenuItem(value: 2, child: Text('Spacious')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setModal(() {
                          draft = value < 0
                              ? draft.copyWith(clearChatDensity: true)
                              : draft.copyWith(chatDensity: value);
                        });
                      },
                    ),
                  ),
                  Text(
                    'Split ratio (${(draft.videoChatRatio * 100).round()}% video)',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Slider(
                    value: draft.videoChatRatio.clamp(0.4, 0.8),
                    min: 0.4,
                    max: 0.8,
                    onChanged: (value) {
                      setModal(() {
                        draft = draft.copyWith(videoChatRatio: value);
                      });
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Player'),
                    trailing: DropdownButton<String>(
                      value: BuildFlags.embedOnly
                          ? 'embed'
                          : (draft.playerBackend?.name ?? 'global'),
                      items: [
                        if (!BuildFlags.embedOnly)
                          const DropdownMenuItem(
                            value: 'global',
                            child: Text('Global'),
                          ),
                        const DropdownMenuItem(
                          value: 'embed',
                          child: Text('Embed'),
                        ),
                        if (!BuildFlags.embedOnly)
                          const DropdownMenuItem(
                            value: 'nativeHls',
                            child: Text('Native HLS'),
                          ),
                      ],
                      onChanged: BuildFlags.embedOnly
                          ? null
                          : (value) {
                              if (value == null) return;
                              setModal(() {
                                if (value == 'global') {
                                  draft = draft.copyWith(
                                    clearPlayerBackend: true,
                                  );
                                } else if (value == 'embed') {
                                  draft = draft.copyWith(
                                    playerBackend: PlayerBackend.embed,
                                  );
                                } else {
                                  draft = draft.copyWith(
                                    playerBackend: PlayerBackend.nativeHls,
                                  );
                                }
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      await _saveProfile(draft);
                      if (context.mounted) Navigator.pop(context);
                      setState(() {
                        _forceEmbedFallback = false;
                      });
                    },
                    child: const Text('Save profile'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final profiles = ref.watch(layoutProfilesControllerProvider);
    final profile =
        profiles[widget.channelLogin.toLowerCase()] ??
        const StreamerLayoutProfile();
    final globalBackend = ref.watch(playerBackendControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    ref.listen(settingsControllerProvider.select((s) => s.autoEnterPip), (
      previous,
      next,
    ) {
      _updateAutoPip(enabled: _isLiveWatch);
    });
    ref.listen(settingsControllerProvider.select((s) => s.keepScreenOn), (
      previous,
      next,
    ) {
      _applyKeepScreenOn(next);
    });
    final preferredBackend = profile.playerBackend ?? globalBackend;
    final isClip = widget.clipId != null;
    final useNative =
        !BuildFlags.embedOnly &&
        !isClip &&
        preferredBackend == PlayerBackend.nativeHls &&
        !_forceEmbedFallback;
    final quality = profile.preferredQuality ?? _quality;
    final showChat = !isClip && profile.chatPlacement != ChatPlacement.hidden;
    final theaterMode = profile.theaterMode;
    final forceSide =
        profile.chatPlacement == ChatPlacement.side ||
        (profile.chatPlacement == ChatPlacement.bottom && isLandscape);
    final videoFlex = (profile.videoChatRatio * 10).round().clamp(4, 8);
    final chatFlex = (10 - videoFlex).clamp(2, 6);

    final playerCore = useNative
        ? NativeHlsPlayer(
            key: _nativeKey,
            externalPlayer: ref.read(miniPlayerMediaKitPlayerProvider),
            channelLogin: widget.vodId == null ? widget.channelLogin : null,
            vodId: widget.vodId,
            initialQuality: quality,
            initialMuted: settings.videoMuted,
            initialVolume: settings.videoVolume,
            resumePosition: _resumePosition,
            initialPlaybackSpeed: settings.playbackSpeed,
            onFailed: _onNativeFailed,
            onEnded: _onPlaybackEnded,
            onQualities: (names) {
              if (!mounted) return;
              setState(() {
                _qualities = names;
                _activeQuality ??= quality;
              });
            },
          )
        : TwitchEmbedPlayer(
            key: _embedKey,
            channelLogin: isClip || widget.vodId != null
                ? null
                : widget.channelLogin,
            vodId: widget.vodId,
            clipId: widget.clipId,
            initialQuality: quality,
            initialMuted: settings.videoMuted,
            initialVolume: settings.videoVolume,
            resumePosition: _resumePosition,
            initialPlaybackSpeed: settings.playbackSpeed,
            onEvent: _onPlayerEvent,
          );

    final player = Semantics(
      label: widget.vodId != null
          ? 'VOD player for ${widget.channelLogin}'
          : widget.clipId != null
          ? 'Clip player for ${widget.channelLogin}'
          : 'Live player for ${widget.channelLogin}',
      container: true,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            playerCore,
            if (_handoffVisible)
              PlaybackHandoffOverlay(
                title: widget.vodId != null ? 'VOD finished' : 'Stream ended',
                loading: _handoffLoading,
                similarStreams: _handoffStreams,
                nextVod: _handoffVod,
                onDismiss: () {
                  setState(() => _handoffVisible = false);
                },
                onOpenStream: _openHandoffStream,
                onOpenVod: _openHandoffVod,
              ),
            if (_sleepTimer.overlayLabel != null)
              Positioned(
                top: 8,
                left: 8,
                child: SleepTimerOverlay(
                  label: _sleepTimer.overlayLabel!,
                  onCancel: () {
                    _sleepTimer.cancel();
                    setState(() {});
                  },
                ),
              ),
          ],
        ),
      ),
    );

    final chat = ChatPanel(
      channelLogin: widget.channelLogin,
      broadcasterId: widget.broadcasterId,
      densityOverride: profile.chatDensity,
    );

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        debugPrint(
          'WatchScreen: PopScope onPopInvokedWithResult - didPop: $didPop, result: $result',
        );
      },
      child: Scaffold(
        appBar: _uiHidden || _fullscreenMode
            ? null
            : AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.clipId != null
                          ? 'Clip'
                          : widget.vodId != null
                          ? 'VOD'
                          : widget.channelLogin,
                    ),
                    if (widget.title != null)
                      Text(
                        widget.title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
                actions: [
                  if (widget.broadcasterId != null)
                    Consumer(
                      builder: (context, ref, _) {
                        final followState = ref.watch(
                          followControllerProvider(widget.broadcasterId!),
                        );
                        final isFollowing =
                            followState.value?.isFollowing ?? false;
                        final isLoading = followState.value?.isLoading ?? false;
                        return IconButton(
                          tooltip: isFollowing ? 'Unfollow' : 'Follow',
                          onPressed: isLoading
                              ? null
                              : () async {
                                  try {
                                    await ref
                                        .read(
                                          followControllerProvider(
                                            widget.broadcasterId!,
                                          ).notifier,
                                        )
                                        .toggle();
                                  } on SignInRequiredException {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                          'Sign in to follow channels',
                                        ),
                                        action: SnackBarAction(
                                          label: 'Sign in',
                                          onPressed: () =>
                                              context.push('/login'),
                                        ),
                                      ),
                                    );
                                  } on Object catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Failed to update follow: $e',
                                              ),
                                            ),
                                          );
                                    }
                                  }
                                },
                          icon: Icon(
                            isFollowing
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isFollowing
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                        );
                      },
                    ),
                  IconButton(
                    tooltip: 'View profile',
                    onPressed: () => context.push(
                      '/profile/${widget.channelLogin}?userId=${widget.broadcasterId}',
                    ),
                    icon: const Icon(Icons.person_outline),
                  ),
                  WatchMuteButton(
                    muted: settings.videoMuted,
                    onPressed: _toggleMute,
                  ),
                  IconButton(
                    tooltip: 'Share',
                    onPressed: () {
                      String url;
                      if (widget.clipId != null && widget.clipId!.isNotEmpty) {
                        url = 'https://clips.twitch.tv/${widget.clipId}';
                      } else if (widget.vodId != null &&
                          widget.vodId!.isNotEmpty) {
                        url = 'https://www.twitch.tv/videos/${widget.vodId}';
                      } else {
                        url = 'https://www.twitch.tv/${widget.channelLogin}';
                      }
                      SharePlus.instance.share(ShareParams(text: url));
                    },
                    icon: const Icon(Icons.share_outlined),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'More options',
                    icon: const Icon(Icons.more_vert),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'quality',
                        child: Row(
                          children: [
                            const Icon(Icons.high_quality_outlined, size: 20),
                            const SizedBox(width: 12),
                            Text(_activeQuality ?? quality),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      for (final q in _qualities)
                        CheckedPopupMenuItem(
                          value: 'quality_$q',
                          checked: (_activeQuality ?? quality) == q,
                          child: Text(q),
                        ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'speed',
                        child: Row(
                          children: [
                            const Icon(Icons.speed_outlined, size: 20),
                            const SizedBox(width: 12),
                            Text('Speed: ${settings.playbackSpeed}x'),
                          ],
                        ),
                      ),
                      for (final s in const [
                        0.25,
                        0.5,
                        0.75,
                        1.0,
                        1.25,
                        1.5,
                        1.75,
                        2.0,
                      ])
                        CheckedPopupMenuItem(
                          value: 'speed_$s',
                          checked: settings.playbackSpeed == s,
                          child: Text(s == 1.0 ? 'Normal' : '${s}x'),
                        ),
                      const PopupMenuDivider(),
                      CheckedPopupMenuItem(
                        value: 'theater',
                        checked: theaterMode,
                        child: Text(
                          theaterMode ? 'Exit theater mode' : 'Theater mode',
                        ),
                      ),
                      CheckedPopupMenuItem(
                        value: 'chat',
                        checked: showChat,
                        child: Text(showChat ? 'Hide chat' : 'Show chat'),
                      ),
                      CheckedPopupMenuItem(
                        value: 'fullscreen',
                        checked: _fullscreenMode,
                        child: Text(
                          _fullscreenMode
                              ? 'Exit fullscreen'
                              : 'Enter fullscreen',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'orientation',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.screen_rotation_outlined,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(_orientationLock.semanticsLabel),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'sleep',
                        child: Row(
                          children: [
                            const Icon(Icons.bedtime_outlined, size: 20),
                            const SizedBox(width: 12),
                            Text(
                              _sleepTimer.isActive
                                  ? 'Sleep timer: ${_sleepTimer.choice.label}'
                                  : 'Sleep timer',
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'layout',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.dashboard_customize_outlined,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Text('Layout profile'),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      if (_pipSupported)
                        PopupMenuItem(
                          value: 'pip',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.picture_in_picture_outlined,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              const Text('Picture in picture'),
                            ],
                          ),
                        ),
                    ],
                    onSelected: (value) async {
                      if (value == 'layout') {
                        _openLayoutSheet();
                      } else if (value == 'pip') {
                        // Keep playback running so the PiP window is not
                        // a frozen/paused frame.
                        await PipService.enter();
                      } else if (value == 'theater') {
                        _saveProfile(
                          profile.copyWith(theaterMode: !theaterMode),
                        );
                      } else if (value == 'chat') {
                        final next = showChat
                            ? ChatPlacement.hidden
                            : (isLandscape
                                  ? ChatPlacement.side
                                  : ChatPlacement.bottom);
                        await _saveProfile(
                          profile.copyWith(chatPlacement: next),
                        );
                        setState(() {});
                      } else if (value == 'fullscreen') {
                        setState(() {
                          _fullscreenMode = !_fullscreenMode;
                          if (!_fullscreenMode) {
                            _uiHidden = false;
                          }
                        });
                      } else if (value == 'orientation') {
                        await _cycleOrientationLock();
                      } else if (value == 'sleep') {
                        await _pickSleepTimer();
                      } else if (value.startsWith('quality_')) {
                        final q = value.substring('quality_'.length);
                        await _setQuality(q);
                      } else if (value.startsWith('speed_')) {
                        final s = double.parse(
                          value.substring('speed_'.length),
                        );
                        await ref
                            .read(settingsControllerProvider.notifier)
                            .setPlaybackSpeed(s);
                        await _nativeKey.currentState?.setPlaybackSpeed(s);
                        await _embedKey.currentState?.setPlaybackSpeed(s);
                      }
                    },
                  ),
                ],
              ),
        body: _uiHidden || _fullscreenMode
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _uiHidden = false;
                    _fullscreenMode = false;
                  });
                  _uiHideTimer?.cancel();
                  _uiHideTimer = Timer(const Duration(seconds: 3), () {
                    if (mounted) setState(() => _uiHidden = true);
                  });
                },
                child: Center(child: player),
              )
            : (theaterMode
                  ? Column(children: [Expanded(child: player)])
                  : forceSide && showChat
                  ? Row(
                      children: [
                        Expanded(flex: videoFlex, child: player),
                        Expanded(
                          flex: chatFlex,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: theme.dividerColor),
                              ),
                            ),
                            child: chat,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        player,
                        if (showChat) Expanded(child: chat),
                      ],
                    )),
      ),
    );
  }
}

/// Icon-only mute control with an explicit TalkBack / VoiceOver label.
class WatchMuteButton extends StatelessWidget {
  const WatchMuteButton({
    super.key,
    required this.muted,
    required this.onPressed,
  });

  final bool muted;
  final VoidCallback? onPressed;

  String get semanticsLabel => muted ? 'Unmute' : 'Mute';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: IconButton(
        tooltip: semanticsLabel,
        onPressed: onPressed,
        icon: Icon(
          muted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
        ),
      ),
    );
  }
}
