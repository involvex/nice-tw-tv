/// Formats how long a stream has been live, e.g. `Live 2h 14m`.
///
/// Negative durations from clock skew clamp to zero. Pass [now] in tests.
String formatLiveUptime(DateTime startedAt, {DateTime? now}) {
  final elapsed = (now ?? DateTime.now()).toUtc().difference(startedAt.toUtc());
  final clamped = elapsed.isNegative ? Duration.zero : elapsed;
  final days = clamped.inDays;
  if (days >= 1) {
    final hours = clamped.inHours - days * 24;
    return hours > 0 ? 'Live ${days}d ${hours}h' : 'Live ${days}d';
  }
  final hours = clamped.inHours;
  if (hours >= 1) {
    final minutes = clamped.inMinutes - hours * 60;
    return 'Live ${hours}h ${minutes}m';
  }
  return 'Live ${clamped.inMinutes}m';
}
