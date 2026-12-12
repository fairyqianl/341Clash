import 'dart:async';

import 'package:fl_clash/common/background_ui_release.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<bool> calls;
  late BackgroundUiRelease release;

  setUp(() {
    calls = [];
    release = BackgroundUiRelease(calls.add);
  });

  test('denies release when saving fails or throws', () async {
    await release.arm(isSafe: () => true, save: () async => false);
    await release.arm(
      isSafe: () => true,
      save: () async => throw StateError('unavailable'),
    );
    expect(calls, isEmpty);
  });

  test('checks eligibility both before and after saving', () async {
    var safe = false;
    var saves = 0;
    Future<bool> save() async {
      saves++;
      safe = false;
      return true;
    }

    await release.arm(isSafe: () => safe, save: save);
    expect(saves, 0);
    safe = true;
    await release.arm(isSafe: () => safe, save: save);
    expect(saves, 1);
    expect(calls, isEmpty);
  });

  test('an old save cannot rearm after a new background transition', () async {
    final saved = Completer<bool>();
    final pending = release.arm(isSafe: () => true, save: () => saved.future);
    release.cancel();
    await release.arm(isSafe: () => true, save: () async => false);
    saved.complete(true);
    await pending;
    expect(calls, isEmpty);
  });

  test('revokes an active permission once during the native delay', () async {
    await release.arm(isSafe: () => true, save: () async => true);
    expect(calls, [true]);
    release.cancel();
    release.cancel();
    expect(calls, [true, false]);
  });
}
