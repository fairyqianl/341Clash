import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

Glyph outboundModeGlyphOf(Mode mode) => switch (mode) {
  Mode.rule => AppGlyphs.rules,
  Mode.global => AppGlyphs.proxies,
  Mode.direct => AppGlyphs.target,
};

bool _hasNoProfile(WidgetRef ref) =>
    ref.watch(currentProfileProvider.select((profile) => profile == null));

/// With no profile there are no rules or proxies, so every mode goes direct.
class _NoProfileNote extends StatelessWidget {
  const _NoProfileNote({required this.style, required this.maxLines});

  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        context.appLocalizations.noProfileDirect,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style.copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

void changeOutboundMode(WidgetRef ref, Mode mode) {
  if (ref.read(patchClashConfigProvider).mode == mode) return;
  ref.read(setupActionProvider.notifier).changeMode(mode);
}

/// Sleek single-row storybook rose-champagne segmented pill bar matching the
/// Miraland Glass Conservatory mockup (compact height so 5 cards breathe on
/// one phone screen).
class OutboundModeCard extends ConsumerWidget {
  const OutboundModeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final appLocalizations = context.appLocalizations;
    if (_hasNoProfile(ref)) {
      return DashboardCard(
        semanticLabel: appLocalizations.outboundMode,
        child: _NoProfileNote(
          style: AppTextStyle.subheadline.of(context),
          maxLines: 2,
        ),
      );
    }
    return DashboardCard(
      semanticLabel: appLocalizations.outboundMode,
      ornateCorners: false,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 9, 10, 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final stacked = constraints.maxWidth < 240 * scale;
          final title = Text(
            appLocalizations.outbound,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.mobileCardTitle(context),
          );
          final track = _NikkiModeTrack(
            current: mode,
            compact: true,
            onSelect: (item) => changeOutboundMode(ref, item),
          );
          final row = Row(
            spacing: 10,
            children: [
              const NikkiMicroIcon(NikkiAssets.iconOutbound, size: 19),
              if (stacked)
                Expanded(child: title)
              else ...[
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth / 3),
                  child: title,
                ),
                Expanded(child: track),
              ],
            ],
          );
          if (!stacked) return row;
          return Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [row, track],
          );
        },
      ),
    );
  }
}

/// The desktop control row's mode switch styled with the same rose-gold track.
class OutboundModeBar extends ConsumerWidget {
  const OutboundModeBar({super.key});

  static const _inset = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = DashboardDensityScope.of(context);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final appLocalizations = context.appLocalizations;
    if (_hasNoProfile(ref)) {
      return DashboardCard(
        semanticLabel: appLocalizations.outboundMode,
        child: _NoProfileNote(
          style: AppTextStyle.subheadline.of(context),
          maxLines: 2,
        ),
      );
    }
    return DashboardCard(
      semanticLabel: appLocalizations.outboundMode,
      ornateCorners: false,
      padding: EdgeInsetsDirectional.fromSTEB(
        dashboardCardPadding(density).left,
        _inset,
        _inset,
        _inset,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: 14,
          children: [
            const NikkiMicroIcon(NikkiAssets.iconOutbound, size: 20),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 4),
              child: Text(
                appLocalizations.outbound,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DashboardText.cardTitle(context),
              ),
            ),
            Expanded(
              child: _NikkiModeTrack(
                current: mode,
                compact: false,
                onSelect: (item) => changeOutboundMode(ref, item),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NikkiModeTrack extends StatelessWidget {
  const _NikkiModeTrack({
    required this.current,
    required this.compact,
    required this.onSelect,
  });

  final Mode current;
  final bool compact;
  final ValueChanged<Mode> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final pillHeight = compact ? 34.0 : 40.0;
    return Container(
      height: pillHeight + 6,
      padding: const EdgeInsets.all(3),
      decoration: ShapeDecoration(
        shape: AppShape.all((pillHeight + 6) / 2).copyWith(
          side: BorderSide(
            color: palette.cardRimEnd.withValues(
              alpha: palette.isDark ? 0.36 : 0.62,
            ),
            width: 0.9,
          ),
        ),
        color: palette.isDark
            ? palette.tone.withValues(alpha: 0.72)
            : const Color(0xA8F6EAF2),
      ),
      child: Row(
        spacing: 4,
        children: [
          for (final item in Mode.values)
            Expanded(
              child: _NikkiModeSegment(
                label: item.label,
                selected: item == current,
                height: pillHeight,
                onTap: () => onSelect(item),
              ),
            ),
        ],
      ),
    );
  }
}

class _NikkiModeSegment extends StatelessWidget {
  const _NikkiModeSegment({
    required this.label,
    required this.selected,
    required this.height,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final fg = selected
        ? const Color(0xFFFFFFFF)
        : palette.inkSecondary;
    final radius = height / 2;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: PressRegion(
        onTap: onTap,
        shape: AppShape.full,
        child: ElasticPress(
          child: AnimatedContainer(
            duration: context.motionDuration(const Duration(milliseconds: 220)),
            curve: Curves.easeOutCubic,
            height: height,
            decoration: ShapeDecoration(
              shape: AppShape.all(radius).copyWith(
                side: BorderSide(
                  color: selected
                      ? (palette.isDark
                            ? palette.champagneLight.withValues(alpha: 0.68)
                            : const Color(0xCCFFFFFF))
                      : palette.cardRimEnd.withValues(
                          alpha: palette.isDark ? 0.22 : 0.36,
                        ),
                  width: selected ? 1.0 : 0.75,
                ),
              ),
              gradient: selected ? palette.activePillGradient : null,
              color: selected
                  ? null
                  : (palette.isDark
                        ? const Color(0x38433166)
                        : const Color(0x70FFFFFF)),
              shadows: selected
                  ? [
                      BoxShadow(
                        color: palette.rose.withValues(
                          alpha: palette.isDark ? 0.36 : 0.30,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                        spreadRadius: -2,
                      ),
                    ]
                  : const [],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (selected)
                  Positioned(
                    top: 1.5,
                    left: 8,
                    right: 8,
                    height: height * 0.38,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: AppShape.all(radius),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFFFFFFFF).withValues(
                              alpha: palette.isDark ? 0.28 : 0.44,
                            ),
                            const Color(0x00FFFFFF),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.footnote
                              .of(context, emphasized: selected)
                              .copyWith(
                                color: fg,
                                shadows: selected
                                    ? const [
                                        Shadow(
                                          color: Color(0x28501A36),
                                          blurRadius: 3,
                                          offset: Offset(0, 1),
                                        ),
                                      ]
                                    : null,
                              ),
                        ),
                      ),
                      if (selected)
                        Text(
                          '✦',
                          style: AppTextStyle.custom(
                            context,
                            size: 9,
                            leading: 9,
                          ).copyWith(
                            color: palette.isDark
                                ? palette.champagneLight
                                : const Color(0xFFFFF8E6),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
