import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/host/app_host.dart';
import 'package:fl_clash/host/generated/host_api.dart' show HostApi;
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/nikki/nikki_backdrop_canvas.dart';
import 'package:fl_clash/nikki/nikki_memory_guard.dart';
import 'package:fl_clash/nikki/nikki_sidebar.dart';
import 'package:fl_clash/providers/mitm.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/icon.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppStateManager extends ConsumerStatefulWidget {
  final Widget child;

  const AppStateManager({super.key, required this.child});

  @override
  ConsumerState<AppStateManager> createState() => _AppStateManagerState();
}

class _AppStateManagerState extends ConsumerState<AppStateManager>
    with WidgetsBindingObserver {
  Timer? _backgroundTrimTimer;

  @override
  void initState() {
    super.initState();
    configureNikkiImageCacheLimits();
    WidgetsBinding.instance.addObserver(this);
    // A desktop build started to the tray mounts while hidden, and a paused
    // render never runs a post-frame callback.
    scheduleMicrotask(() {
      if (mounted) {
        _updateVisible(WidgetsBinding.instance.lifecycleState);
        unawaited(ref.read(systemActionProvider.notifier).readLocalIp());
      }
    });
    var pendingGroups = false;
    var pendingCovers = false;
    void warmGroups() {
      pendingGroups = !ref.read(appVisibleProvider);
      if (pendingGroups) return;
      final groups = ref.read(groupsProvider);
      unawaited(precacheTargetIcons(groups.map((group) => group.icon)));
    }

    void warmCovers() {
      pendingCovers = !ref.read(appVisibleProvider);
      if (pendingCovers) return;
      if (ref.read(iconSetsProvider).value case final iconSets?) {
        unawaited(precacheTargetIcons(iconSets.map((set) => set.cover)));
      }
    }

    ref.listenManual(groupsProvider, (prev, next) {
      if (prev != next) warmGroups();
    }, fireImmediately: true);
    ref.listenManual(
      iconSetsProvider,
      (_, _) => warmCovers(),
      fireImmediately: true,
    );
    ref.listenManual(appVisibleProvider, (_, visible) {
      if (!visible) return;
      if (pendingGroups) warmGroups();
      if (pendingCovers) warmCovers();
    });
    ref.listenManual(needUpdateGroupsProvider, (prev, next) {
      if (prev != next) {
        ref.read(proxiesActionProvider.notifier).updateGroupsDebounce();
      }
    });
    if (system.hasTunnelExtension) {
      // For what MCP can do only while the app is open.
      ref.listenManual(appVisibleProvider, (_, shown) {
        final told = host.client.send(HostApi.uiShown(shown: shown));
        unawaited(
          told.onError<Object>(
            (error, _) => commonPrint.log(
              'The host does not know whether it is seen: '
              '${compactError(error)}',
              logLevel: LogLevel.warning,
            ),
          ),
        );
      }, fireImmediately: true);
    }
    ref.listenManual(ignoredInboundsProvider, (_, next) {
      if (next != null) {
        _showIgnoredInbounds(next);
      }
    });
  }

  @override
  void dispose() {
    _backgroundTrimTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleBackgroundMemoryTrim() {
    _backgroundTrimTimer?.cancel();
    _backgroundTrimTimer = Timer(const Duration(milliseconds: 1800), () {
      _backgroundTrimTimer = null;
      if (!mounted || ref.read(appVisibleProvider)) {
        return;
      }
      clearNonCoreUiCaches();
      clearIconMemoryCaches();
    });
  }

  void _showIgnoredInbounds(IgnoredInboundsNotice notice) {
    dialogs.showBanner(
      currentAppLocalizations.ignoredInbounds(notice.count),
      level: BannerLevel.warning,
      onTap: () => _editProfile(notice.profileId),
    );
  }

  void _editProfile(int profileId) {
    final context = rootNavigatorKey.currentContext;
    final profile = ref.read(profilesProvider).getProfile(profileId);
    if (context == null || profile == null) {
      return;
    }
    unawaited(navigationPort?.editProfile(context, profile));
  }

  void _updateVisible(AppLifecycleState? state) {
    ref.read(appVisibleProvider.notifier).shown = switch (state) {
      null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => false,
    };
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    _updateVisible(state);
    if (state == AppLifecycleState.paused) {
      unawaited(ref.read(systemActionProvider.notifier).saveSettings());
    }
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _scheduleBackgroundMemoryTrim();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _backgroundTrimTimer?.cancel();
      _backgroundTrimTimer = null;
      // Where the Core runs in an extension, nothing tells the app of a network.
      if (system.hasTunnelExtension) {
        unawaited(ref.read(systemActionProvider.notifier).updateLocalIp());
      }
      unawaited(ref.read(locationPermissionsProvider.notifier).refresh());
      // A certificate removed meanwhile stops decryption before the next start.
      if (ref.read(patchClashConfigProvider).mitm.enable) {
        unawaited(ref.read(mitmTrustStateProvider.notifier).refresh());
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        ref.read(watchedProbesProvider).resumed();
      });
    }
  }

  @override
  void didChangePlatformBrightness() {
    ref.read(themeActionProvider.notifier).updateBrightness();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class AppEnvManager extends ConsumerWidget {
  final Widget child;

  const AppEnvManager({super.key, required this.child});

  String? _bannerMessage({required bool developerBuild}) {
    if (developerBuild) {
      return 'DEVELOPER';
    }
    if (!globalState.isPre) {
      return null;
    }
    return kDebugMode ? 'DEBUG' : globalState.appEnv.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = _bannerMessage(
      developerBuild: ref.watch(isDeveloperBuildProvider),
    );
    if (message == null) {
      return child;
    }
    return Banner(
      message: message,
      location: BannerLocation.topEnd,
      child: child,
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.items,
    required this.currentIndex,
    required this.viewMode,
    required this.onSelected,
  });

  final List<NavigationItem> items;
  final int currentIndex;
  final ViewMode viewMode;
  final void Function(int index) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canExpand = canExpandSidebar(viewMode);
    final sidebarExpanded = ref.watch(
      appSettingProvider.select((state) => state.sidebarExpanded),
    );
    final version = ref.watch(versionProvider);
    return NikkiNavigationSidebar(
      items: items,
      selectedIndex: currentIndex,
      expanded: canExpand && sidebarExpanded,
      onSelected: onSelected,
      onToggle: canExpand
          ? () {
              ref
                  .read(appSettingProvider.notifier)
                  .update(
                    (state) =>
                        state.copyWith(sidebarExpanded: !state.sidebarExpanded),
                  );
            }
          : null,
      windowControls: windowControlsOverSidebar(
        isMacOS: system.isMacOS,
        version: version,
      ),
    );
  }
}

class _SidePaddingRemoved extends StatelessWidget {
  const _SidePaddingRemoved({
    required this.left,
    required this.right,
    required this.child,
  });

  final bool left;
  final bool right;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeLeft: left,
      removeRight: right,
      child: child,
    );
  }
}

class AppSidebarContainer extends ConsumerWidget {
  final Widget child;

  const AppSidebarContainer({super.key, required this.child});

  void _updateSideBarWidth(WidgetRef ref, double contentWidth) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sideWidthProvider.notifier).value =
          ref.read(viewSizeProvider.select((state) => state.width)) -
          contentWidth;
    });
  }

  void _handleToPage(WidgetRef ref, PageLabel pageLabel) {
    final focusNode = FocusManager.instance.primaryFocus;
    final focusContext = focusNode?.context;
    final preserveNavigationFocus =
        focusContext?.findAncestorWidgetOfExactType<NikkiNavigationSidebar>() !=
        null;
    ref.read(currentPageLabelProvider.notifier).toPage(pageLabel);
    if (!preserveNavigationFocus || focusNode == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (focusNode.context != null && focusNode.canRequestFocus) {
        focusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(navigationStateProvider);
    final navigationItems = navigationState.navigationItems;
    final viewMode = navigationState.viewMode;
    final currentIndex = navigationState.currentIndex;
    final backdropOpacity = ref.watch(windowBlurProvider);
    final palette = NikkiPalette.of(context);
    final page = SurfaceLevel.page.colorOf(context.colorScheme);
    final chrome = palette.dockFill;
    void onSelected(int index) {
      _handleToPage(ref, navigationItems[index].label);
    }

    final hasSidebar = viewMode != ViewMode.mobile;
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    final showWindowBackdrop = hasSidebar && backdropOpacity == null;
    final sidebarFill = backdropOpacity != null
        ? chrome.withValues(alpha: backdropOpacity)
        : chrome.withValues(alpha: palette.isDark ? 0.78 : 0.72);
    final layout = Row(
      children: [
        AnimatedVisibility.sidebar(
          visible: hasSidebar,
          child: Surface(
            color: sidebarFill,
            shape: BorderDirectional(
              end: BorderSide(color: palette.dockRim, width: 0.9),
            ),
            child: _SidePaddingRemoved(
              left: !isLtr,
              right: isLtr,
              child: _Sidebar(
                items: navigationItems,
                currentIndex: currentIndex,
                viewMode: viewMode,
                onSelected: onSelected,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: ClipRect(
            child: LayoutBuilder(
              builder: (_, constraints) {
                _updateSideBarWidth(ref, constraints.maxWidth);
                return _SidePaddingRemoved(
                  left: hasSidebar && isLtr,
                  right: hasSidebar && !isLtr,
                  child: child,
                );
              },
            ),
          ),
        ),
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (showWindowBackdrop)
          const NikkiBackdropCanvas()
        else
          ColoredBox(color: backdropOpacity != null ? Colors.transparent : page),
        layout,
      ],
    );
  }
}
