import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import 'card.dart';

const _minSpeedScale = 8 * 1024.0;

const _chartBleed = 3.0;

enum TrafficDirection {
  upload,
  download;

  num of(Traffic traffic) => this == upload ? traffic.up : traffic.down;

  Glyph get glyph => this == upload ? AppGlyphs.arrowUp : AppGlyphs.arrowDown;

  Color colorOf(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return this == upload ? palette.uploadChart : palette.downloadChart;
  }

  Color glyphColorOf(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return this == upload ? palette.uploadChart : palette.downloadChart;
  }

  String labelOf(BuildContext context) => this == upload
      ? context.appLocalizations.upload
      : context.appLocalizations.download;
}

String _speedUnit(TrafficShow show) => '${show.unit}/s';

class _Figure extends StatelessWidget {
  const _Figure({
    required this.show,
    required this.unit,
    required this.style,
    required this.unitStyle,
  });

  final TrafficShow show;
  final String unit;
  final AppTextStyle style;
  final AppTextStyle unitStyle;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: show.value,
            style: DashboardText.figure(context, style),
          ),
          TextSpan(
            text: ' $unit',
            style: DashboardText.unit(context, unitStyle),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.clip,
    );
  }
}

/// The zero line is the chart's bottom: a card lets the chart bleed past its
/// edge so idle traffic, or none sampled yet, leaves no line.
class _SpeedChart extends StatelessWidget {
  const _SpeedChart({required this.direction, required this.traffics});

  final TrafficDirection direction;
  final FixedList<Traffic> traffics;

  @override
  Widget build(BuildContext context) {
    return LineChart(
      values: [
        for (final traffic in traffics.list) direction.of(traffic).toDouble(),
      ],
      revision: traffics.revision,
      capacity: traffics.maxLength,
      minScale: _minSpeedScale,
      baselineRatio: 1,
      color: direction.colorOf(context),
    );
  }
}

/// The upload or the download on its own desktop card.
class SpeedCard extends ConsumerWidget {
  const SpeedCard({super.key, required this.direction});

  final TrafficDirection direction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = DashboardDensityScope.of(context);
    final compact = density.isCompact;
    final scale = DashboardDensityScope.scaleOf(context);
    final padding = dashboardCardPadding(density);
    final appLocalizations = context.appLocalizations;
    final traffics = ref.watch(trafficsProvider);
    final total = ref.watch(
      totalTrafficProvider.select((state) => direction.of(state)),
    );
    final current = direction.of(traffics.list.safeLast(const Traffic()));
    final peak = traffics.list.fold<num>(
      0,
      (peak, traffic) => math.max(peak, direction.of(traffic)),
    );
    final speed = current.traffic;
    final palette = NikkiPalette.of(context);
    final hasTraffic = traffics.list.any((t) => direction.of(t) > 0);
    return DashboardCard(
      padding: EdgeInsets.zero,
      semanticLabel: direction.labelOf(context),
      clipBehavior: Clip.antiAlias,
      gradient: direction == TrafficDirection.upload
          ? palette.uploadTileGradient
          : palette.downloadTileGradient,
      child: Stack(
        children: [
          Positioned(
            left: -_chartBleed,
            right: -_chartBleed,
            bottom: -_chartBleed,
            height: compact ? 62 : 88,
            child: RepaintBoundary(
              child: hasTraffic
                  ? _SpeedChart(direction: direction, traffics: traffics)
                  : _IdleSpeedWave(
                      color: direction.colorOf(context),
                      secondary: direction == TrafficDirection.upload
                          ? palette.lilac
                          : palette.mint,
                      isDark: palette.isDark,
                      phaseShift:
                          direction == TrafficDirection.upload ? 0.0 : 1.4,
                    ),
            ),
          ),
          Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 24 * scale,
                  child: Row(
                    spacing: 8,
                    children: [
                      GlyphIcon(
                        direction.glyph,
                        size: 18,
                        color: direction.glyphColorOf(context),
                      ),
                      Text(
                        direction.labelOf(context),
                        maxLines: 1,
                        style: DashboardText.cardTitle(context),
                      ),
                      Expanded(
                        child: Text(
                          appLocalizations.trafficPeak(
                            '${dashboardTraffic(peak)}/s',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: DashboardText.label(context),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 6 : 10),
                _Figure(
                  show: speed,
                  unit: _speedUnit(speed),
                  style: compact
                      ? AppTextStyle.largeTitle
                      : AppTextStyle.display,
                  unitStyle: AppTextStyle.subheadline,
                ),
                const SizedBox(height: 2),
                Text(
                  appLocalizations.trafficTotal(dashboardTraffic(total)),
                  maxLines: 1,
                  style: DashboardText.label(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The phone's single card: both directions side by side.
class NetworkSpeedCard extends ConsumerWidget {
  const NetworkSpeedCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final traffics = ref.watch(trafficsProvider);
    final total = ref.watch(totalTrafficProvider);
    final latest = traffics.list.safeLast(const Traffic());
    return DashboardCard(
      semanticLabel: context.appLocalizations.networkSpeed,
      child: Column(
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.speed,
            nikkiIcon: NikkiAssets.iconSpeed,
            title: context.appLocalizations.networkSpeed,
          ),
          const SizedBox(height: 10),
          Row(
            spacing: 10,
            children: [
              for (final direction in TrafficDirection.values)
                Expanded(
                  child: _SpeedTile(
                    direction: direction,
                    speed: direction.of(latest),
                    total: direction.of(total),
                    traffics: traffics,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Keeps one shape at every width, growing only when the text needs more. The
/// chart fills the tile under the title row, behind the figure and the total.
class _SpeedTile extends StatelessWidget {
  const _SpeedTile({
    required this.direction,
    required this.speed,
    required this.total,
    required this.traffics,
  });

  final TrafficDirection direction;
  final num speed;
  final num total;
  final FixedList<Traffic> traffics;

  static const _aspectRatio = 1.95;
  static const _padding = EdgeInsets.fromLTRB(12, 10, 12, 10);
  static const _titleGap = 3.0;
  static const _bleed = 2.0;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final color = direction.glyphColorOf(context);
    final show = speed.traffic;
    final scale = DashboardDensityScope.scaleOf(context);
    final chartTop =
        _padding.top + _titleGap + AppTextStyle.footnote.leading * scale;
    final hasTraffic = traffics.list.any((t) => direction.of(t) > 0);
    const tileRadius = DashboardCorner.mobileBlock;
    return LayoutBuilder(
      builder: (context, constraints) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(tileRadius),
          child: Container(
            constraints: BoxConstraints(
              minHeight: math.max(76.0, constraints.maxWidth / _aspectRatio),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tileRadius),
              gradient: direction == TrafficDirection.upload
                  ? palette.uploadTileGradient
                  : palette.downloadTileGradient,
            ),
            child: CustomPaint(
              foregroundPainter: NikkiOrnateFramePainter(
                radius: tileRadius,
                palette: palette,
                ornateCorners: false,
                strokeWidth: 1.0,
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: -_bleed,
                    right: -_bleed,
                    top: chartTop,
                    bottom: -_bleed,
                    child: RepaintBoundary(
                      child: hasTraffic
                          ? _SpeedChart(direction: direction, traffics: traffics)
                          : _IdleSpeedWave(
                              color: direction.colorOf(context),
                              secondary: direction == TrafficDirection.upload
                                  ? palette.lilac
                                  : palette.mint,
                              isDark: palette.isDark,
                              phaseShift:
                                  direction == TrafficDirection.upload ? 0.0 : 1.4,
                            ),
                    ),
                  ),
                  Padding(
                    padding: _padding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: 4,
                          children: [
                            GlyphIcon(direction.glyph, size: 14, color: color),
                            Flexible(
                              child: Text(
                                direction.labelOf(context),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.caption1
                                    .of(context, emphasized: true)
                                    .copyWith(color: palette.inkSecondary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: _titleGap),
                        _Figure(
                          show: show,
                          unit: _speedUnit(show),
                          style: AppTextStyle.title3,
                          unitStyle: AppTextStyle.caption1,
                        ),
                        Text(
                          context.appLocalizations.trafficTotal(
                            dashboardTraffic(total),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DashboardText.label(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Serene pastel silk wave painted inside idle speed windows so `0 B/s` still
/// echoes the dreamy wave curves from the Miraland Glass Conservatory theme.
class _IdleSpeedWave extends StatelessWidget {
  const _IdleSpeedWave({
    required this.color,
    required this.secondary,
    required this.isDark,
    required this.phaseShift,
  });

  final Color color;
  final Color secondary;
  final bool isDark;
  final double phaseShift;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _IdleSpeedWavePainter(
        color: color,
        secondary: secondary,
        isDark: isDark,
        phaseShift: phaseShift,
      ),
    );
  }
}

class _IdleSpeedWavePainter extends CustomPainter {
  const _IdleSpeedWavePainter({
    required this.color,
    required this.secondary,
    required this.isDark,
    required this.phaseShift,
  });

  final Color color;
  final Color secondary;
  final bool isDark;
  final double phaseShift;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final baseY = size.height * 0.72;
    final amp = math.min(size.height * 0.16, 7.0);
    final line = Path();
    final area = Path();
    const steps = 40;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = size.width * t;
      final y =
          baseY -
          amp * math.sin(t * math.pi * 2.6 + phaseShift) -
          amp * 0.45 * math.cos(t * math.pi * 5.0 + phaseShift);
      if (i == 0) {
        line.moveTo(x, y);
        area.moveTo(x, size.height);
        area.lineTo(x, y);
      } else {
        line.lineTo(x, y);
        area.lineTo(x, y);
      }
    }
    area
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: isDark ? 0.22 : 0.16),
            secondary.withValues(alpha: isDark ? 0.14 : 0.14),
            const Color(0x00FFFFFF),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.65
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.72 : 0.56),
            secondary.withValues(alpha: isDark ? 0.65 : 0.52),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_IdleSpeedWavePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.secondary != secondary ||
      oldDelegate.isDark != isDark ||
      oldDelegate.phaseShift != phaseShift;
}
