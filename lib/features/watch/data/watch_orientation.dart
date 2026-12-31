import 'package:flutter/services.dart';

enum WatchOrientationLock { auto, landscape, portrait }

extension WatchOrientationLockX on WatchOrientationLock {
  WatchOrientationLock get next => switch (this) {
    WatchOrientationLock.auto => WatchOrientationLock.landscape,
    WatchOrientationLock.landscape => WatchOrientationLock.portrait,
    WatchOrientationLock.portrait => WatchOrientationLock.auto,
  };

  String get label => switch (this) {
    WatchOrientationLock.auto => 'Auto',
    WatchOrientationLock.landscape => 'Landscape',
    WatchOrientationLock.portrait => 'Portrait',
  };

  String get semanticsLabel => 'Orientation: $label';

  List<DeviceOrientation> get preferredOrientations => switch (this) {
    WatchOrientationLock.auto => DeviceOrientation.values,
    WatchOrientationLock.landscape => const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ],
    WatchOrientationLock.portrait => const [DeviceOrientation.portraitUp],
  };
}

const kWatchDefaultOrientations = <DeviceOrientation>[
  DeviceOrientation.portraitUp,
];

Future<void> applyWatchOrientation(WatchOrientationLock lock) {
  return SystemChrome.setPreferredOrientations(lock.preferredOrientations);
}

Future<void> restoreWatchOrientation() {
  return SystemChrome.setPreferredOrientations(kWatchDefaultOrientations);
}
