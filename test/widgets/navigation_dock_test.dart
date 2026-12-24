import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fl_clash/common/app_ports.dart';
import 'package:fl_clash/common/l10n_labels.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/nikki/nikki_navigation_dock.dart';
import 'package:fl_clash/pages/home.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/navigation.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../helpers/test_app.dart';
import '../helpers/host_scaffold.dart';

part 'navigation_dock_frames.dart';

const _mobileSize = Size(400, 800);

final _lens = find.descendant(
  of: find.byType(FloatingNavigationBar),
  matching: find.byType(PositionedDirectional),
);
const _addLabel = 'Add';

IconButtonData _addAction() {
  return IconButtonData(
    glyph: AppGlyphs.add,
    onPressed: () {},
    tooltip: _addLabel,
  );
}

Widget _page(String title, {IconButtonData? primaryAction}) {
  return Scaffold(
    title: title,
    primaryAction: primaryAction,
    body: Text('page:$title'),
  );
}

class _PrismDockHost extends ConsumerWidget {
  const _PrismDockHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(navigationStateProvider);
    final items = state.navigationItems;
    return Stack(
      fit: StackFit.expand,
      children: [
        items[state.currentIndex].builder(context),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 0,
          child: BarItemPresence.held(
            child: NavigationDock(
              destinations: [
                for (final item in items)
                  NavigationDockDestination(
                    glyph: item.glyph,
                    label: item.label.label,
                  ),
              ],
              selectedIndex: state.currentIndex,
              onSelected: (index) {
                ref.read(currentPageLabelProvider.notifier).toPage(
                  items[index].label,
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

Future<ProviderContainer> _pumpPrismDock(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) => _pumpPage(tester, const _PrismDockHost(), overrides: overrides);

Future<ProviderContainer> _pumpPage(
  WidgetTester tester,
  Widget page, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = _mobileSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      profilesProvider.overrideWithValue([
        const Profile(id: 1, autoUpdateDuration: Duration.zero),
      ]),
      suspendProvider.overrideWithValue(false),
      ...overrides,
      navigationItemsStateProvider.overrideWithValue(
        NavigationItemsState(
          value: [
            NavigationItem(
              glyph: AppGlyphs.dashboard,
              label: PageLabel.dashboard,
              builder: (_) => _page('dashboard'),
            ),
            NavigationItem(
              glyph: AppGlyphs.profiles,
              label: PageLabel.profiles,
              builder: (_) => _page('profiles', primaryAction: _addAction()),
            ),
            NavigationItem(
              glyph: AppGlyphs.tools,
              label: PageLabel.tools,
              builder: (_) => _page('tools'),
            ),
          ],
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).value = _mobileSize;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(includeNavigatorKey: false, child: page),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _pumpDock(WidgetTester tester, List<String> labels) {
  return tester.pumpWidget(
    TestApp(
      child: HostScaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: NavigationDock(
            destinations: [
              for (final label in labels)
                NavigationDockDestination(glyph: AppGlyphs.tools, label: label),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    ),
  );
}

Future<ValueNotifier<int>> _pumpSelectableDock(
  WidgetTester tester,
  List<String> labels,
) async {
  final selected = ValueNotifier(0);
  addTearDown(selected.dispose);
  await tester.pumpWidget(
    TestApp(
      child: HostScaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ValueListenableBuilder(
            valueListenable: selected,
            builder: (_, index, _) => NavigationDock(
              destinations: [
                for (final label in labels)
                  NavigationDockDestination(
                    glyph: AppGlyphs.tools,
                    label: label,
                  ),
              ],
              selectedIndex: index,
              onSelected: (index) => selected.value = index,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return selected;
}

// A press only paints, so its swell shows in the paint transform.
Rect _painted(WidgetTester tester, RenderObject box, Rect resting) {
  Matrix4? transform;
  expect(
    box,
    paints..everything((method, arguments) {
      if (method == #transform) {
        transform ??= Matrix4.fromFloat64List(arguments.single as Float64List);
      }
      return true;
    }),
  );
  final local = Offset.zero & resting.size;
  return (transform == null
          ? local
          : MatrixUtils.transformRect(transform!, local))
      .shift(resting.topLeft);
}

void main() {
  setUp(() {
    navigationPort = navigation;
    addTearDown(() => navigationPort = null);
  });

  testWidgets('the Nikki dock stays centered while changing pages', (
    tester,
  ) async {
    final container = await _pumpPage(tester, const HomePage());
    final dock = find.byType(NikkiNavigationDock);
    final before = tester.getRect(dock);
    expect(before.center.dx, _mobileSize.width / 2);
    final tools = find.descendant(
      of: dock,
      matching: find.text(PageLabel.tools.label),
    );
    await tester.tap(tools);
    await tester.pumpAndSettle();
    expect(container.read(currentPageLabelProvider), PageLabel.tools);
    expect(tester.widget<NikkiNavigationDock>(dock).selectedIndex, 2);
    expect(tester.getRect(dock), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the dock stays centred alone on every page, the dashboard '
      'included', (tester) async {
    final container = await _pumpPrismDock(tester);

    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    expect(bar.center.dx, _mobileSize.width / 2);

    await tester.drag(
      find.byType(FloatingNavigationBar),
      Offset(bar.width * 0.7, 0),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(container.read(currentPageLabelProvider), PageLabel.tools);
    final alone = tester.getRect(find.byType(FloatingNavigationBar));
    expect(alone.center.dx, _mobileSize.width / 2);
    expect(alone.width, lessThan(_mobileSize.width - 40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap that just misses the bar still reaches it', (
    tester,
  ) async {
    final container = await _pumpPrismDock(tester);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final extent = (bar.width - 8) / 3;
    final tools = bar.left + 4 + extent * 2.5;

    await tester.tapAt(Offset(tools, bar.bottom + 12));
    await tester.pumpAndSettle();
    expect(container.read(currentPageLabelProvider), PageLabel.dashboard);

    await tester.tapAt(Offset(tools, bar.bottom + 6));
    await tester.pumpAndSettle();
    expect(container.read(currentPageLabelProvider), PageLabel.tools);

    final alone = tester.getRect(find.byType(FloatingNavigationBar));
    await tester.tapAt(Offset(alone.left - 6, alone.top - 6));
    await tester.pumpAndSettle();
    expect(container.read(currentPageLabelProvider), PageLabel.dashboard);
  });

  testWidgets('the lens keeps up with a finger that never pauses', (
    tester,
  ) async {
    await _pumpPrismDock(tester);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final extent = (bar.width - 8) / 3;
    var finger = Offset(bar.left + 4 + extent / 2, bar.center.dy);
    final gesture = await tester.startGesture(finger);
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 30; i++) {
      finger += Offset(extent * 2 / 30, 0);
      await gesture.moveTo(finger);
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(tester.getCenter(_lens).dx, closeTo(finger.dx, extent * 0.3));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the lens moving repaints the dock and not the page', (
    tester,
  ) async {
    await _pumpPrismDock(tester);
    final page = tester.renderObject<RenderRepaintBoundary>(
      find
          .ancestor(
            of: find.byType(_PrismDockHost),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final extent = (bar.width - 8) / 3;
    var finger = Offset(bar.left + 4 + extent / 2, bar.center.dy);
    final gesture = await tester.startGesture(finger);
    await tester.pump(const Duration(milliseconds: 16));
    page.debugResetMetrics();
    for (var i = 0; i < 10; i++) {
      finger += Offset(extent / 10, 0);
      await gesture.moveTo(finger);
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(page.debugSymmetricPaintCount + page.debugAsymmetricPaintCount, 0);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the lens stops asking for frames once its wobble cannot show', (
    tester,
  ) async {
    final container = await _pumpPrismDock(tester);
    container.read(currentPageLabelProvider.notifier).toPage(PageLabel.tools);
    await tester.pump();
    var elapsed = Duration.zero;
    while (tester.binding.hasScheduledFrame && elapsed.inSeconds < 3) {
      await tester.pump(const Duration(milliseconds: 16));
      elapsed += const Duration(milliseconds: 16);
    }
    expect(elapsed, lessThan(const Duration(milliseconds: 1200)));
  });

  testWidgets('a flick carries the lens on to the next item', (tester) async {
    final container = await _pumpPrismDock(tester);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final extent = (bar.width - 8) / 3;
    final start = Offset(bar.left + 4 + extent / 2, bar.center.dy);

    Future<void> drag(Duration duration) async {
      await tester.timedDragFrom(start, Offset(extent * 0.35, 0), duration);
      await tester.pumpAndSettle();
    }

    await drag(const Duration(seconds: 1));
    expect(container.read(currentPageLabelProvider), PageLabel.dashboard);

    await drag(const Duration(milliseconds: 50));
    expect(container.read(currentPageLabelProvider), PageLabel.profiles);
  });

  testWidgets('a press lifts the lens past the bar until it is let go', (
    tester,
  ) async {
    await _pumpPrismDock(tester);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final resting = tester.getRect(_lens);
    expect(resting.height, bar.height - 8);

    final gesture = await tester.startGesture(resting.center);
    await tester.pumpAndSettle();
    final lifted = tester.getRect(_lens);
    expect(lifted.top, lessThan(bar.top));
    expect(lifted.bottom, greaterThan(bar.bottom));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(_lens), resting);
  });

  testWidgets('a quick tap lifts the lens all the way before it drops', (
    tester,
  ) async {
    await _pumpPrismDock(tester);
    final resting = tester.getRect(_lens);
    final hold = await tester.startGesture(resting.center);
    await tester.pumpAndSettle();
    final held = tester.getRect(_lens).height - resting.height;
    await hold.up();
    await tester.pumpAndSettle();

    final tap = await tester.startGesture(resting.center);
    await tester.pump(const Duration(milliseconds: 40));
    await tap.up();
    var lifted = 0.0;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      lifted = math.max(lifted, tester.getRect(_lens).height - resting.height);
    }
    expect(lifted, greaterThan(held * 0.97));

    await tester.pumpAndSettle();
    expect(tester.getRect(_lens), resting);
  });

  for (final (quality, lifted) in [
    (LiquidGlassQuality.standard, 2),
    (LiquidGlassQuality.ultra, 3),
  ]) {
    testWidgets('on ${quality.name} glass the dock and a lifted lens are panes '
        'of glass', (tester) async {
      tester.view.physicalSize = _mobileSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        TestApp(
          wrapInProviderScope: true,
          homeBuilder: (child) => HostScaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: LiquidGlassScope(
                enabled: true,
                quality: quality,
                child: child,
              ),
            ),
          ),
          child: NavigationDock(
            destinations: const [
              NavigationDockDestination(glyph: AppGlyphs.dashboard, label: 'a'),
              NavigationDockDestination(glyph: AppGlyphs.tools, label: 'b'),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final glass = find.byType(LiquidGlass);
      expect(glass, findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('b')),
      );
      await tester.pumpAndSettle();
      expect(glass, findsNWidgets(lifted));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(glass, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the bar swells under a pointer and stretches past its end', (
    tester,
  ) async {
    await _pumpPrismDock(tester);
    final bar = find.byType(FloatingNavigationBar);
    final resting = tester.getRect(bar);
    Rect painted() => _painted(tester, tester.renderObject(bar), resting);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(resting.center);
    await tester.pumpAndSettle();
    final hovered = painted();
    expect(hovered.center, resting.center);
    expect(hovered.width, greaterThan(resting.width));

    await mouse.down(resting.center);
    await tester.pumpAndSettle();
    final pressed = painted();
    expect(tester.getRect(bar), resting);
    expect(pressed.center, resting.center);
    expect(pressed.width, greaterThan(hovered.width));
    expect(pressed.height, greaterThan(resting.height));

    await mouse.moveTo(resting.centerRight + const Offset(80, 0));
    await tester.pumpAndSettle();
    final pulled = painted();
    expect(pulled.center.dx, greaterThan(resting.center.dx + 4));
    expect(pulled.width, greaterThan(pressed.width));

    await mouse.up();
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(painted(), resting);
  });

  testWidgets(
    'a hovering pointer highlights and draws only the item under it',
    (tester) async {
      await _pumpPrismDock(
        tester,
        overrides: [
          currentPageLabelProvider.overrideWithBuild((_, _) => PageLabel.tools),
        ],
      );
      final bar = find.byType(FloatingNavigationBar);
      final tools = find
          .descendant(of: bar, matching: find.byType(GlyphIcon))
          .last;
      final resting = tester.getRect(tools);
      // The lens is drawn first, so the highlight is the last positioned child.
      final positioned = find.descendant(
        of: bar,
        matching: find.byType(Positioned),
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(resting.center + const Offset(30, 0));
      await tester.pumpAndSettle();
      final hovered = tester.getRect(tools);
      expect(hovered.width, moreOrLessEquals(resting.width));
      expect(positioned, findsNWidgets(2));
      final highlight =
          tester.getCenter(positioned.last).dx - resting.center.dx;
      final drawn = hovered.center.dx - resting.center.dx;
      expect(drawn, greaterThan(0.5));
      expect(drawn, moreOrLessEquals(highlight / 2, epsilon: 0.5));
      expect(highlight, lessThan(30));
      expect(
        tester.getRect(positioned.first),
        rectMoreOrLessEquals(tester.getRect(positioned.last)),
      );

      await mouse.moveTo(resting.center - const Offset(80, 0));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(
          tester.getRect(tools).center.dx,
          inInclusiveRange(resting.center.dx - 0.5, hovered.center.dx),
        );
      }
      await tester.pumpAndSettle();
      expect(tester.getCenter(tools).dx, moreOrLessEquals(resting.center.dx));

      await mouse.moveTo(resting.center);
      await tester.pumpAndSettle();

      await mouse.down(resting.center);
      await tester.pumpAndSettle();
      expect(positioned, findsOneWidget);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(positioned, findsNWidgets(2));

      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(tester.getCenter(tools).dx, moreOrLessEquals(resting.center.dx));
      expect(positioned, findsOneWidget);
    },
  );

  testWidgets('a tap leaves no highlight behind', (tester) async {
    await _pumpPrismDock(tester);
    final bar = find.byType(FloatingNavigationBar);
    final tools = find
        .descendant(of: bar, matching: find.byType(GlyphIcon))
        .last;
    final positioned = find.descendant(
      of: bar,
      matching: find.byType(Positioned),
    );

    final finger = await tester.createGesture();
    addTearDown(finger.removePointer);
    await finger.addPointer(location: Offset.zero);
    await finger.moveTo(tester.getCenter(tools));
    await tester.pumpAndSettle();
    expect(positioned, findsOneWidget);

    await finger.down(tester.getCenter(tools));
    await finger.up();
    await tester.pumpAndSettle();
    expect(positioned, findsOneWidget);
  });

  for (final floating in [true, false]) {
    testWidgets('a phone page shows its primary action in its bar above a '
        '${floating ? 'floating' : 'fixed'} navigation bar', (tester) async {
      final container = await _pumpPage(tester, const HomePage());
      container
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(floatingNavigationBar: floating));
      container
          .read(currentPageLabelProvider.notifier)
          .toPage(PageLabel.profiles);
      await tester.pumpAndSettle();

      final action = find.byWidgetPredicate(
        (widget) =>
            widget is AppBarActionButton && widget.data.tooltip == _addLabel,
      );
      expect(action, findsOneWidget);
      expect(
        find.ancestor(of: action, matching: find.byType(AppBar)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('four destinations keep to their width, and five fill the row '
      'up to the widest iPhone and center past it', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<Rect> pumpBar(double width, int count) async {
      tester.view.physicalSize = Size(width, 800);
      await _pumpDock(tester, [
        for (var index = 0; index < count; index++) '$index',
      ]);
      return tester.getRect(find.byType(FloatingNavigationBar));
    }

    final four = await pumpBar(560, 4);
    expect(four.center.dx, 280);
    expect(four.width, 360);
    for (final width in [402.0, 440.0]) {
      final five = await pumpBar(width, 5);
      expect(five.left, 21);
      expect(five.right, width - 21);
    }
    for (final width in [441.0, 500.0, 600.0]) {
      final five = await pumpBar(width, 5);
      expect(five.width, 398);
      expect(five.center.dx, width / 2);
    }
  });

  testWidgets('five destinations rest as wide as iOS 27 rests them, and '
      'crowd the way it does', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<double> lensWidthAt(double width) async {
      tester.view.physicalSize = Size(width, 800);
      await _pumpDock(tester, ['0', '1', '2', '3', '4']);
      return tester.getRect(_lens).width;
    }

    // UIKit's tab bar rests its lens 77 and 84.6 dp wide at 402 and 440. Below
    // 398 it overlaps neighbours by 20, so the lens is 84 on a 64 pitch at 390
    // and jumps from 85.4 at 397 to 76.2 at 398.
    expect(await lensWidthAt(402), closeTo(77, 0.01));
    expect(await lensWidthAt(398), closeTo(76.2, 0.01));
    expect(await lensWidthAt(397), closeTo(85.4, 0.01));
    expect(await lensWidthAt(390), closeTo(84, 0.01));
    expect(await lensWidthAt(375), closeTo(81, 0.01));
    expect(await lensWidthAt(440), closeTo(84.6, 0.01));
    expect(await lensWidthAt(600), closeTo(84.6, 0.01));
  });

  testWidgets('a destination stands its glyph and label where iOS 27 does', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpDock(tester, ['Home', 'Apps', 'Logs', 'Tools', 'More']);

    final bar = find.byType(FloatingNavigationBar);
    final top = tester.getRect(bar).top;
    final glyph = tester.getRect(
      find.descendant(of: bar, matching: find.byType(GlyphIcon)).first,
    );
    final label = tester.getRect(
      find.descendant(of: bar, matching: find.text('Home')),
    );
    expect(glyph.center.dy - top, 24);
    expect(label.top - top, 39);
    expect(label.height, 12);
  });

  testWidgets('destinations rest where UIKit sets them out by their labels, '
      'overlapping by 20 where it crowds them', (tester) async {
    for (final bar in _uikitTabBars) {
      for (final MapEntry(key: width, value: frames) in bar.frames.entries) {
        final lenses = NavigationDock.restingLensesOf(width - 42, bar.labels);
        final reason = '${bar.name} at $width';
        for (final (index, (start, extent)) in frames.indexed) {
          expect(lenses[index].start, closeTo(start, 0.05), reason: reason);
          expect(lenses[index].width, closeTo(extent, 0.05), reason: reason);
        }
      }
    }
  });

  testWidgets('a long label widens its destination at its neighbours\' '
      'expense before it shrinks', (tester) async {
    tester.view.physicalSize = const Size(340, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpDock(tester, ['Home', 'Apps', 'Logs', 'Profile']);

    final bar = find.byType(FloatingNavigationBar);
    final lenses = NavigationDock.restingLensesOf(298, [40, 40, 40, 70]);
    expect(lenses.last.width, greaterThan(lenses.first.width + 30));
    expect(
      tester.getRect(_lens).width,
      moreOrLessEquals(lenses.first.width, epsilon: 0.01),
    );
    final texts = tester.widgetList<Text>(
      find.descendant(of: bar, matching: find.byType(Text)),
    );
    expect(texts.map((text) => text.style!.fontSize).toSet(), {10});
    expect(
      find.descendant(of: bar, matching: find.byType(Tooltip)),
      findsNothing,
    );
  });

  testWidgets('a label still too long shrinks to fit, then ellipsizes behind '
      'a tooltip', (tester) async {
    tester.view.physicalSize = const Size(340, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<List<Text>> pumpLabels(String label) async {
      await _pumpDock(tester, ['Home', 'Apps', label]);
      return tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(FloatingNavigationBar),
              matching: find.byType(Text),
            ),
          )
          .toList();
    }

    final tooltips = find.descendant(
      of: find.byType(FloatingNavigationBar),
      matching: find.byType(Tooltip),
    );

    var labels = await pumpLabels('Profiles!');
    final shrunk = labels.first.style!.fontSize!;
    expect(shrunk, lessThan(10));
    expect(shrunk, greaterThan(9));
    expect(labels.map((text) => text.style!.fontSize).toSet(), {shrunk});
    expect(tooltips, findsNothing);

    labels = await pumpLabels('Configuration');
    expect(labels.first.style!.fontSize, closeTo(9, 0.001));
    expect(tester.widget<Tooltip>(tooltips).message, 'Configuration');
  });

  testWidgets('a label too long for even the narrowest share leaves every '
      'destination room for its glyph', (tester) async {
    final lenses = NavigationDock.restingLensesOf(298, [40, 40, 40, 600]);
    for (final lens in lenses.take(3)) {
      expect(lens.width, moreOrLessEquals(52));
    }
    expect(lenses.last.start + lenses.last.width, moreOrLessEquals(294));
  });

  testWidgets('a drag across destinations of unequal width settles on the one '
      'whose center is nearest', (tester) async {
    tester.view.physicalSize = const Size(440, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const labels = ['Dashboard', 'Proxies', 'Requests', 'Profiles', 'Tools'];
    final selected = await _pumpSelectableDock(tester, labels);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final lenses = NavigationDock.restingLensesOf(bar.width, [
      for (final label in labels) label.length * 10.0,
    ]);
    expect(lenses.map((lens) => lens.width).toSet(), hasLength(4));
    double centerOf(int index) =>
        bar.left + lenses[index].start + lenses[index].width / 2;
    Rect restingOf(int index) => Rect.fromLTWH(
      bar.left + lenses[index].start,
      bar.top + 4,
      lenses[index].width,
      bar.height - 8,
    );

    for (final (from, to, share, settled) in [
      (0, 3, 1.0, 3),
      (3, 4, 0.4, 3),
      (3, 4, 0.6, 4),
      (4, 1, 1.0, 1),
    ]) {
      final end = centerOf(from) + (centerOf(to) - centerOf(from)) * share;
      final gesture = await tester.startGesture(
        Offset(centerOf(from), bar.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 16));
      for (var step = 1; step <= 40; step++) {
        await gesture.moveTo(
          Offset(
            centerOf(from) + (end - centerOf(from)) * step / 40,
            bar.center.dy,
          ),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(selected.value, settled, reason: 'from $from toward $to');
      expect(tester.getRect(_lens), rectMoreOrLessEquals(restingOf(settled)));
    }
  });

  testWidgets('a tap just inside a wide destination\'s edge selects it, not '
      'the narrow one past the midpoint of their centers', (tester) async {
    tester.view.physicalSize = const Size(402, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const labels = ['Dashboard', 'Apps', 'Requests', 'Profiles', 'Tools'];
    final selected = await _pumpSelectableDock(tester, labels);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final lenses = NavigationDock.restingLensesOf(bar.width, [
      for (final label in labels) label.length * 10.0,
    ]);
    final (first, second) = (lenses[0], lenses[1]);
    final overlap = first.start + first.width - second.start;
    final edge = bar.left + first.start + first.width - overlap / 2;
    final midpoint =
        bar.left +
        (first.start + first.width / 2 + second.start + second.width / 2) / 2;
    expect(edge - midpoint, greaterThan(2));

    await tester.tapAt(Offset(edge + 1, bar.center.dy));
    await tester.pumpAndSettle();
    expect(selected.value, 1);
    await tester.tapAt(Offset(edge - 1, bar.center.dy));
    await tester.pumpAndSettle();
    expect(selected.value, 0);
  });

  testWidgets('a bar too narrow for its destinations lays them out empty '
      'rather than negative', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final count in [3, 5]) {
      tester.view.physicalSize = const Size(50, 800);
      await _pumpDock(tester, [for (var i = 0; i < count; i++) '$i']);
      final cells = tester.widgetList<SizedBox>(
        find.descendant(
          of: find.byType(FloatingNavigationBar),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox &&
                widget.width != null &&
                widget.child?.runtimeType.toString() == '_FloatingBarItem',
          ),
        ),
      );
      expect(cells, hasLength(count));
      for (final cell in cells) {
        expect(cell.width, greaterThanOrEqualTo(0));
      }
    }
  });

  testWidgets('a tap on a narrow destination between wide ones selects it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const labels = ['Dashboard', 'Apps', 'Requests', 'Profiles', 'Tools'];
    final selected = await _pumpSelectableDock(tester, labels);
    final bar = tester.getRect(find.byType(FloatingNavigationBar));
    final lenses = NavigationDock.restingLensesOf(bar.width, [
      for (final label in labels) label.length * 10.0,
    ]);
    final apps = lenses[1];
    await tester.tapAt(
      Offset(bar.left + apps.start + apps.width / 2, bar.center.dy),
    );
    await tester.pumpAndSettle();
    expect(selected.value, 1);
    expect(tester.getRect(_lens).width, moreOrLessEquals(apps.width));
  });

  testWidgets('a quick tap swells an elastic press all the way', (
    tester,
  ) async {
    await tester.pumpWidget(
      const TestApp(
        child: Center(
          child: ElasticPress(
            child: ColoredBox(
              color: Color(0xFF2196F3),
              child: SizedBox.square(dimension: 40),
            ),
          ),
        ),
      ),
    );
    final press = find.byType(ElasticPress);
    final resting = tester.getRect(press);
    Rect painted() => _painted(tester, tester.renderObject(press), resting);

    final gesture = await tester.startGesture(resting.center);
    await tester.pump(const Duration(milliseconds: 40));
    await gesture.up();
    var swollen = resting.width;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      swollen = math.max(swollen, painted().width);
    }
    expect(swollen, greaterThan(resting.width * 1.24));

    await tester.pumpAndSettle();
    expect(painted(), resting);
  });

  testWidgets('a pointer lifts a tonal button part way, with no state layer', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        child: Center(
          child: TonalButtonTheme(
            child: ElasticPress(
              child: IconButton(
                tooltip: _addLabel,
                onPressed: () {},
                icon: const GlyphIcon(AppGlyphs.add),
              ),
            ),
          ),
        ),
      ),
    );
    final press = find.byType(ElasticPress);
    final resting = tester.getRect(press);
    double width() =>
        _painted(tester, tester.renderObject(press), resting).width;
    CardSurface surface() => tester.widget<CardSurface>(
      find.descendant(
        of: find.byType(IconButton),
        matching: find.byType(CardSurface),
      ),
    );
    final fill = surface().fill;
    expect(surface().look, PressLook.none);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(resting.center);
    await tester.pumpAndSettle();
    final hovered = width();
    expect(hovered, greaterThan(resting.width * 1.05));
    expect(surface().fill, fill);

    await mouse.down(resting.center);
    await tester.pumpAndSettle();
    expect(width(), greaterThan(hovered));
    expect(surface().fill, fill);

    await mouse.up();
    await tester.pumpAndSettle();
    expect(width(), moreOrLessEquals(hovered));

    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(width(), resting.width);
    await mouse.removePointer();
  });

  testWidgets('a pointer trembling on the edge of a tonal button keeps it '
      'lifted', (tester) async {
    await tester.pumpWidget(
      TestApp(
        child: Center(
          child: TonalButton(
            size: TonalButtonSize.bar,
            glyph: AppGlyphs.sync,
            label: _addLabel,
            onPressed: () {},
          ),
        ),
      ),
    );
    final press = find.byType(ElasticPress);
    final resting = tester.getRect(press);
    double width() =>
        _painted(tester, tester.renderObject(press), resting).width;
    final inside = resting.centerRight - const Offset(1, 0);
    final outside = resting.centerRight + const Offset(1, 0);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: outside);
    await tester.pumpAndSettle();
    expect(width(), resting.width);

    await mouse.moveTo(inside);
    await tester.pumpAndSettle();
    final hovered = width();
    expect(hovered, greaterThan(resting.width));
    for (var i = 0; i < 7; i++) {
      await mouse.moveTo(i.isEven ? outside : inside);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(width(), moreOrLessEquals(hovered));

    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(width(), resting.width);
    await mouse.removePointer();
  });

  testWidgets(
    'an elastic button leaves a press to the swell and keeps the icon theme',
    (tester) async {
      await tester.pumpWidget(
        TestApp(
          child: HostScaffold(
            body: IconTheme.merge(
              data: const IconThemeData(fill: 1),
              child: Row(
                children: [
                  ElasticButton(
                    child: IconButton.filled(
                      tooltip: _addLabel,
                      onPressed: () {},
                      icon: const GlyphIcon(AppGlyphs.add),
                    ),
                  ),
                  ElasticButton(
                    child: FilledButton(
                      onPressed: () {},
                      child: const Text(_addLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      for (final button in [IconButton, FilledButton]) {
        expect(
          tester
              .widget<CardSurface>(
                find.descendant(
                  of: find.byType(button),
                  matching: find.byType(CardSurface),
                ),
              )
              .look,
          PressLook.none,
        );
      }
      expect(
        IconTheme.of(tester.element(find.byType(GlyphIcon).first)).fill,
        1,
      );
    },
  );
}
