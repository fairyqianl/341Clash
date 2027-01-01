import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/nikki/nikki_hero_medallion.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const outboundMorphDuration = Duration(milliseconds: 450);

class OutboundStartToggle extends ConsumerStatefulWidget {
  const OutboundStartToggle({
    super.key,
    required this.size,
    required this.running,
    required this.suspended,
  });

  final double size;
  final bool running;
  final bool suspended;

  @override
  ConsumerState<OutboundStartToggle> createState() => _OutboundStartToggleState();
}

class _OutboundStartToggleState extends ConsumerState<OutboundStartToggle> {
  final _buttonKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final labels = context.appLocalizations;
    final running = widget.running;
    final suspended = widget.suspended;
    final requested =
        ref.watch(runStateProvider.select((s) => s.pendingRun)) ?? running;
    Widget button(VoidCallback onTap) => NikkiHeroMedallion(
      key: _buttonKey,
      size: widget.size,
      enabled: true,
      running: running,
      suspended: suspended,
      tooltip: suspended
          ? labels.suspended
          : requested
          ? labels.stop
          : labels.start,
      onTap: onTap,
    );
    if (!suspended) {
      return button(() => ref.read(commonActionProvider.notifier).toggleRunning());
    }
    return PopupAnchor(
      bare: true,
      targetBuilder: button,
      popupBuilder: (_) => const _PausedMenu(),
    );
  }
}

class BloomStartToggle extends OutboundStartToggle {
  const BloomStartToggle({
    super.key,
    required super.size,
    required super.running,
    required super.suspended,
  });

  static const overhang = 0.05;
  static const closedShare = 0.92;
}

class _PausedMenu extends ConsumerWidget {
  const _PausedMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final canResume = ref.watch(
      runStateProvider.select((state) => state.canResume),
    );
    final action = ref.read(setupActionProvider.notifier);
    ref.listen(runPausedProvider, (_, paused) {
      if (!paused && ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(context).pop();
      }
    });
    return PopupMenu(
      items: [
        if (canResume)
          PopupMenuItem(
            label: appLocalizations.resumeHere,
            onPressed: () =>
                unawaited(globalState.safeRun(() => action.resume(on: true))),
          ),
        PopupMenuItem(
          label: appLocalizations.stop,
          onPressed: () =>
              unawaited(globalState.safeRun(() => action.setRunning(false))),
        ),
      ],
    );
  }
}
