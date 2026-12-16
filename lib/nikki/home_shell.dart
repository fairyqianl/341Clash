import 'dart:async';

import 'package:fl_clash/common/background_ui_release.dart';
import 'package:fl_clash/common/boot_record.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/core.dart';
import 'package:fl_clash/nikki/nikki_backdrop_canvas.dart';
import 'package:fl_clash/nikki/nikki_memory_guard.dart';
import 'package:fl_clash/nikki/nikki_navigation_dock.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/nikki/nikki.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart';

bool usesRootNavigator(WidgetRef ref, PageLabel label) {
  final mobile = ref.watch(isMobileViewProvider);
  return ref.watch(
    stackedDestinationsProvider.select(
      (stacked) => mobile && !stacked.contains(label),
    ),
  );
}

class NikkiHomeShell extends ConsumerStatefulWidget {
  const NikkiHomeShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NikkiHomeShell> createState() => _NikkiHomeShellState();
}

class _NikkiHomeShellState extends ConsumerState<NikkiHomeShell> {
  static const _hibernateDelay = Duration(milliseconds: 1500);

  Timer? _hibernateTimer;
  bool _hibernated = false;
  final _release = BackgroundUiRelease((allowed) {
    unawaited(app?.setBackgroundUiReleaseAllowed(allowed));
  });

  @override
  void initState() {
    super.initState();
    if (!system.isAndroid) return;
    ref.listenManual(appVisibleProvider, (_, visible) {
      _syncHibernate(visible);
    });
    ref.listenManual(configProvider, (_, _) => _release.cancel());
    ref.listenManual(vpnOptionsProvider, (_, _) => _release.cancel());
    ref.listenManual(androidServiceViewProvider, (_, _) => _release.cancel());
    ref.listenManual(
      appUpdateStateProvider.select((state) => state is! UpdateIdle),
      (_, _) => _release.cancel(),
    );
  }

  void _syncHibernate(bool visible) {
    if (visible) {
      _hibernateTimer?.cancel();
      _hibernateTimer = null;
      _release.cancel();
      if (_hibernated && mounted) {
        setState(() => _hibernated = false);
      }
      return;
    }
    if (_hibernated || _hibernateTimer != null) {
      return;
    }
    _hibernateTimer = Timer(_hibernateDelay, () {
      _hibernateTimer = null;
      if (!mounted || ref.read(appVisibleProvider)) {
        return;
      }
      // Keep the tree intact if the user switched away briefly while editing a
      // pushed form or modal dialog (e.g. copying a subscription URL).
      if (ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      setState(() => _hibernated = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !ref.read(appVisibleProvider)) {
          clearNonCoreUiCaches();
          clearIconMemoryCaches();
        }
      });
      unawaited(_release.arm(isSafe: _canRelease, save: _saveBeforeRelease));
    });
  }

  bool _canRelease() {
    if (!mounted ||
        !ref.read(initProvider) ||
        ref.read(appVisibleProvider) ||
        ModalRoute.of(context)?.isCurrent != true ||
        ref.read(appUpdateStateProvider) is! UpdateIdle ||
        ref.read(updateActionProvider.notifier).isInstallingUpdate) {
      return false;
    }
    final view = ref.read(androidServiceViewProvider);
    final observed = view.last;
    if (!view.known || observed == null || !observed.settled || observed.paused) {
      return false;
    }
    final running = observed.actual?.options;
    final requested = ref.read(vpnOptionsProvider);
    return running != null &&
        !requested.isLoading &&
        !requested.hasError &&
        running.effective == requested.value?.effective;
  }

  Future<bool> _saveBeforeRelease() async {
    if (!await preferences.saveConfig(ref.read(configProvider))) return false;
    return (await preferences.getBootRecord())?.stage == BootStage.running;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hibernated && ModalRoute.of(context)?.isCurrent != true) {
      _release.cancel();
    }
  }

  @override
  void dispose() {
    _hibernateTimer?.cancel();
    _release.cancel();
    super.dispose();
  }

  void _handleToPage(PageLabel pageLabel, WidgetRef ref) {
    ref.read(currentPageLabelProvider.notifier).toPage(pageLabel);
  }

  @override
  Widget build(BuildContext context) {
    if (_hibernated) {
      final palette = NikkiPalette.of(context);
      return ColoredBox(
        color: palette.isDark
            ? const Color(0xFF171126)
            : const Color(0xFFFFF6FA),
      );
    }
    final state = ref.watch(navigationStateProvider);
    final isMobile = state.viewMode == ViewMode.mobile;
    final showBar = usesRootNavigator(ref, state.pageLabel);
    final navigationItems = state.navigationItems;
    final floating = ref.watch(
      appSettingProvider.select((state) => state.floatingNavigationBar),
    );
    final backdropOpacity = ref.watch(windowBlurProvider);
    final showShellBackdrop = isMobile || backdropOpacity != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (showShellBackdrop)
          const NikkiBackdropCanvas()
        else
          const SizedBox.shrink(),
        Positioned.fill(
          child: Surface.transparent(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: FocusTraversalGroup(
                          policy: PageTraversalPolicy(),
                          child: BottomInsetScope(
                            inset: showBar && floating
                                ? NavigationDock.insetOf(context)
                                : 0,
                            child: _BodyPadding(
                              hasBottomBar: showBar,
                              child: widget.child,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom: 0,
                        child: AnimatedVisibility.bottomNavigation(
                          visible: showBar && floating,
                          child: BarItemPresence.held(
                            child: _NavigationPadding(
                              child: NikkiNavigationDock(
                                items: navigationItems,
                                selectedIndex: state.currentIndex,
                                onSelected: (index) {
                                  _handleToPage(
                                    navigationItems[index].label,
                                    ref,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedVisibility.bottomNavigation(
                  visible: showBar && !floating,
                  child: _NavigationPadding(
                    child: NikkiNavigationBar(
                      items: navigationItems,
                      selectedIndex: state.currentIndex,
                      onSelected: (index) {
                        _handleToPage(navigationItems[index].label, ref);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BodyPadding extends StatelessWidget {
  const _BodyPadding({required this.hasBottomBar, required this.child});

  final bool hasBottomBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      removeTop: false,
      removeBottom: hasBottomBar,
      removeLeft: hasBottomBar,
      removeRight: hasBottomBar,
      context: context,
      child: child,
    );
  }
}

class _NavigationPadding extends StatelessWidget {
  const _NavigationPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      removeTop: true,
      removeBottom: false,
      removeLeft: true,
      removeRight: true,
      context: context,
      child: child,
    );
  }
}
