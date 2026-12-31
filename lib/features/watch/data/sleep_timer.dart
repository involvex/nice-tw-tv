import 'dart:async';

enum SleepTimerChoice { off, oneMinute, fifteen, thirty, sixty, endOfVideo }

extension SleepTimerChoiceX on SleepTimerChoice {
  String get label => switch (this) {
    SleepTimerChoice.off => 'Off',
    SleepTimerChoice.oneMinute => '1 min',
    SleepTimerChoice.fifteen => '15 min',
    SleepTimerChoice.thirty => '30 min',
    SleepTimerChoice.sixty => '60 min',
    SleepTimerChoice.endOfVideo => 'End of video',
  };

  Duration? get duration => switch (this) {
    SleepTimerChoice.off || SleepTimerChoice.endOfVideo => null,
    SleepTimerChoice.oneMinute => const Duration(minutes: 1),
    SleepTimerChoice.fifteen => const Duration(minutes: 15),
    SleepTimerChoice.thirty => const Duration(minutes: 30),
    SleepTimerChoice.sixty => const Duration(minutes: 60),
  };

  bool get waitsForPlaybackEnd => this == SleepTimerChoice.endOfVideo;
}

String formatSleepCountdown(Duration remaining) {
  final total = remaining.inSeconds.clamp(0, 24 * 60 * 60);
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

typedef SleepTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

Timer defaultSleepTimerFactory(Duration duration, void Function() callback) {
  return Timer.periodic(duration, (_) => callback());
}

/// Countdown sleep timer. Duration choices tick every second; [endOfVideo]
/// waits for [notifyPlaybackEnded] instead of a clock.
class SleepTimerController {
  SleepTimerController({
    required this.onTick,
    required this.onExpire,
    DateTime Function()? now,
    SleepTimerFactory? createPeriodic,
  }) : _now = now ?? DateTime.now,
       _createPeriodic = createPeriodic ?? defaultSleepTimerFactory;

  final void Function() onTick;
  final void Function() onExpire;
  final DateTime Function() _now;
  final SleepTimerFactory _createPeriodic;

  SleepTimerChoice choice = SleepTimerChoice.off;
  DateTime? deadline;
  Timer? _ticker;
  var _expired = false;

  bool get isActive => choice != SleepTimerChoice.off;

  Duration? remaining([DateTime? now]) {
    if (choice.waitsForPlaybackEnd) return null;
    final end = deadline;
    if (end == null) return null;
    final left = end.difference(now ?? _now());
    if (left.isNegative) return Duration.zero;
    return left;
  }

  String? get overlayLabel {
    if (!isActive) return null;
    if (choice.waitsForPlaybackEnd) return 'Sleep at end';
    final left = remaining();
    if (left == null) return null;
    return 'Sleep ${formatSleepCountdown(left)}';
  }

  void start(SleepTimerChoice next) {
    cancel();
    choice = next;
    _expired = false;
    final duration = next.duration;
    if (duration == null) {
      onTick();
      return;
    }
    deadline = _now().add(duration);
    _ticker = _createPeriodic(const Duration(seconds: 1), _onTick);
    onTick();
  }

  void notifyPlaybackEnded() {
    if (!choice.waitsForPlaybackEnd) return;
    _expire();
  }

  void cancel() {
    _ticker?.cancel();
    _ticker = null;
    deadline = null;
    choice = SleepTimerChoice.off;
    _expired = false;
  }

  void dispose() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onTick() {
    final left = remaining();
    onTick();
    if (left != null && left <= Duration.zero) {
      _expire();
    }
  }

  void _expire() {
    if (_expired) return;
    _expired = true;
    _ticker?.cancel();
    _ticker = null;
    deadline = null;
    choice = SleepTimerChoice.off;
    onExpire();
  }
}
