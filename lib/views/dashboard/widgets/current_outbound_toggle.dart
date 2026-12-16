import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/nikki/nikki_hero_medallion.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const outboundMorphDuration = Duration(milliseconds: 450);

class OutboundStartToggle extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = context.appLocalizations;
    final requested =
        ref.watch(androidServiceViewProvider.select((s) => s.last?.wanted)) ??
        running;
    return NikkiHeroMedallion(
      size: size,
      enabled: true,
      running: running,
      suspended: suspended,
      tooltip: suspended
          ? labels.suspended
          : requested
          ? labels.stop
          : labels.start,
      onTap: () => ref.read(commonActionProvider.notifier).toggleRunning(),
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
