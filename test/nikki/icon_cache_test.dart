import 'dart:async';
import 'dart:typed_data';

import 'package:fl_clash/widgets/icon.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const src = 'https://example.com/deferred.svg';
  const icons = [src];
  var reads = 0;

  setUp(() {
    clearIconMemoryCaches();
    reads = 0;
  });

  tearDown(() {
    readRemoteIcon = null;
    clearIconMemoryCaches();
  });

  test('a late response cannot refill a cleared icon cache', () async {
    final response = Completer<Uint8List>();
    readRemoteIcon = (_) {
      reads++;
      return Stream.fromFuture(response.future);
    };

    final pending = precacheTargetIcons(icons);
    expect(reads, 1);
    clearIconMemoryCaches();
    response.complete(Uint8List(1));
    await pending;
    await precacheTargetIcons(icons);
    expect(reads, 2);
    await precacheTargetIcons(icons);
    expect(reads, 2);
  });

  test('an empty response cannot suppress the next icon lookup', () async {
    readRemoteIcon = (_) {
      reads++;
      return Stream.value(Uint8List(reads == 1 ? 0 : 1));
    };
    await precacheTargetIcons(icons);
    await precacheTargetIcons(icons);
    await precacheTargetIcons(icons);
    expect(reads, 2);
  });
}
