import 'dart:typed_data';

import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/manager/app_manager.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/icon.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';
import '../helpers/host.dart';
import '../helpers/shown_run.dart';
import '../helpers/test_database_providers.dart';

void main() {
  hostWidgets('hidden group changes only prefetch the latest visible icons', (
    tester,
  ) async {
    const cover = 'https://example.com/cover.svg';
    const sets = [
      IconSet(
        id: 1,
        name: 'Icons',
        icons: [IconSetIcon(name: 'Cover', url: cover)],
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        isDeveloperBuildProvider.overrideWithValue(true),
        iconSetsProvider.overrideWith(() => TestIconSets(sets)),
      ],
    );
    addTearDown(container.dispose);
    final maxBytes = imageCache.maximumSizeBytes;
    final maxEntries = imageCache.maximumSize;
    addTearDown(() {
      imageCache.maximumSizeBytes = maxBytes;
      imageCache.maximumSize = maxEntries;
      readRemoteIcon = null;
      clearIconMemoryCaches();
    });

    final reads = <String>[];
    readRemoteIcon = (src) {
      reads.add(src);
      return Stream.value(Uint8List(1));
    };
    final screens = container.read(screensSeenProvider.notifier);
    screens.value = false;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AppStateManager(child: SizedBox()),
      ),
    );
    final groups = container.read(groupsProvider.notifier);
    Group group(int index) => Group(
      type: GroupType.URLTest,
      name: 'Auto',
      icon: 'https://example.com/$index.svg',
    );

    for (var index = 0; index < 40; index++) {
      groups.value = [group(index)];
      await tester.pump();
    }
    expect(reads.length, 0);
    screens.value = true;
    await tester.pump();
    expect(reads, unorderedEquals([group(39).icon, cover]));
    groups.value = [group(40)];
    await tester.pump();
    expect(reads, unorderedEquals([group(39).icon, cover, group(40).icon]));
    await tester.pumpWidget(const SizedBox());
  });

  hostWidgets('background trim evicts icons without resetting sessions', (
    tester,
  ) async {
    final mocks = coreMocks();
    when(() => mocks.api.releaseMemory()).thenAnswer((_) async {});
    final container = ProviderContainer(
      overrides: [
        isDeveloperBuildProvider.overrideWithValue(true),
        runStateProvider.overrideWith(ShownRun.new),
        coreHandlerProvider.overrideWithValue(mocks.controller),
        iconSetsProvider.overrideWith(TestIconSets.new),
      ],
    );
    addTearDown(container.dispose);
    final maxBytes = imageCache.maximumSizeBytes;
    final maxEntries = imageCache.maximumSize;
    final lifecycle = tester.binding.handleAppLifecycleStateChanged;
    addTearDown(() {
      lifecycle(AppLifecycleState.resumed);
      imageCache.maximumSizeBytes = maxBytes;
      imageCache.maximumSize = maxEntries;
      readRemoteIcon = null;
      clearIconMemoryCaches();
    });

    const icons = ['https://example.com/trim.svg'];
    var reads = 0;
    readRemoteIcon = (src) {
      reads++;
      return Stream.value(Uint8List(1));
    };
    container.shownRun.showCore(CoreStatus.connected);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AppStateManager(child: SizedBox()),
      ),
    );
    const delay = Duration(seconds: 2);
    await precacheTargetIcons(icons);
    await tester.pump(delay);
    expect(container.read(appVisibleProvider), isTrue);
    lifecycle(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 1));
    lifecycle(AppLifecycleState.resumed);
    await tester.pump(delay);
    await precacheTargetIcons(icons);
    expect(reads, 1);

    lifecycle(AppLifecycleState.hidden);
    lifecycle(AppLifecycleState.paused);
    await tester.pump(delay);
    expect(container.read(appVisibleProvider), isFalse);
    await precacheTargetIcons(icons);
    expect(reads, 2);
    verifyNever(() => mocks.api.releaseMemory());

    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    container.shownRun.showCore(CoreStatus.disconnected);
    lifecycle(AppLifecycleState.hidden);
    await tester.pump(delay);
    await precacheTargetIcons(icons);
    expect(reads, 3);

    lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    container.shownRun.showCore(CoreStatus.connected);
    lifecycle(AppLifecycleState.hidden);
    lifecycle(AppLifecycleState.inactive);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(delay);
    await precacheTargetIcons(icons);
    expect(reads, 3);
    verifyNever(() => mocks.api.releaseMemory());
  });
}
