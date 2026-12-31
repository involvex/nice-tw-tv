import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nice_tv/features/watch/data/watch_orientation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('orientation lock cycles Auto → Landscape → Portrait → Auto', () {
    expect(WatchOrientationLock.auto.next, WatchOrientationLock.landscape);
    expect(WatchOrientationLock.landscape.next, WatchOrientationLock.portrait);
    expect(WatchOrientationLock.portrait.next, WatchOrientationLock.auto);
  });

  test('preferred orientations match each lock', () {
    expect(
      WatchOrientationLock.auto.preferredOrientations,
      DeviceOrientation.values,
    );
    expect(WatchOrientationLock.landscape.preferredOrientations, [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    expect(WatchOrientationLock.portrait.preferredOrientations, [
      DeviceOrientation.portraitUp,
    ]);
    expect(kWatchDefaultOrientations, [DeviceOrientation.portraitUp]);
  });

  test('apply and restore talk to SystemChrome', () async {
    final calls = <List<String>>[];
    testerBindingSetOrientationHandler(calls);
    addTearDown(clearOrientationHandler);

    await applyWatchOrientation(WatchOrientationLock.landscape);
    await restoreWatchOrientation();

    expect(calls, [
      ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
      ['DeviceOrientation.portraitUp'],
    ]);
  });
}

void testerBindingSetOrientationHandler(List<List<String>> calls) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          calls.add((call.arguments as List<dynamic>).cast<String>());
        }
        return null;
      });
}

void clearOrientationHandler() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, null);
}
