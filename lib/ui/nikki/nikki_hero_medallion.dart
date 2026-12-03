import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

/// Signature Miraland Hero centerpiece for the Dashboard status card.
///
/// Renders our high-resolution left-side flower-fairy Nikki (running / idle /
/// suspended) nested proudly inside a hand-drawn baroque golden botanical vine
/// wreath with paired leaves, crown blossoms, and gentle orbiting Whimstars,
/// while preserving 100% of FlClash's tooltip, Semantics, and ElasticPress UX.
class NikkiHeroMedallion extends StatefulWidget {
  const NikkiHeroMedallion({
    super.key,
    required this.size,
    required this.enabled,
    required this.running,
    required this.suspended,
    required this.tooltip,
    required this.onTap,
  });

  final double size;
  final bool enabled;
  final bool running;
  final bool suspended;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<NikkiHeroMedallion> createState() => _NikkiHeroMedallionState();
}

class _NikkiHeroMedallionState extends State<NikkiHeroMedallion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );
  var _hovered = false;
  var _focused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncOrbit();
  }

  @override
  void didUpdateWidget(NikkiHeroMedallion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.running != widget.running ||
        oldWidget.suspended != widget.suspended) {
      _syncOrbit();
    }
  }

  void _syncOrbit() {
    final shouldAnimate =
        widget.running && !widget.suspended && !context.disableAnimations;
    if (shouldAnimate) {
      if (!_orbit.isAnimating) {
        _orbit.repeat();
      }
    } else {
      _orbit.stop();
    }
  }

  @override
  void dispose() {
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final palette = NikkiPalette.of(context);
    final size = widget.size;
    final enabled = widget.enabled;
    final active = widget.running && !widget.suspended;

    final heroAsset = widget.suspended
        ? NikkiAssets.heroError
        : widget.running
        ? NikkiAssets.heroRunning
        : NikkiAssets.heroIdle;

    final auraColor = !enabled
        ? palette.tone2
        : widget.suspended
        ? palette.coral
        : active
        ? palette.mint
        : palette.rose;

    final goldMain = widget.suspended
        ? palette.coral
        : active
        ? palette.champagne
        : palette.champagne.withValues(alpha: palette.isDark ? 0.85 : 0.90);

    final coreContent = SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // 1. Soft luminous fairy halo radiating behind the botanical wreath
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    auraColor.withValues(
                      alpha: active
                          ? (palette.isDark ? 0.34 : 0.24)
                          : (palette.isDark ? 0.22 : 0.16),
                    ),
                    palette.champagneLight.withValues(
                      alpha: active
                          ? (palette.isDark ? 0.16 : 0.22)
                          : (palette.isDark ? 0.08 : 0.12),
                    ),
                    const Color(0x00FFFFFF),
                  ],
                  stops: const [0.0, 0.62, 1.0],
                ),
              ),
            ),
          ),
          // 2. Ornate baroque golden botanical vine wreath + leaves + blossoms
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _orbit,
              builder: (_, _) => CustomPaint(
                painter: _NikkiBotanicalWreathPainter(
                  phase: _orbit.value,
                  goldColor: goldMain,
                  goldLight: palette.champagneLight,
                  accentColor: auraColor,
                  isDark: palette.isDark,
                  active: active,
                  hovered: enabled && _hovered,
                  focusRing: _focused
                      ? focusRingSide(colorScheme, standsOff: true)
                      : null,
                ),
              ),
            ),
          ),
          // 3. Large crisp 3-state flower-fairy Nikki proudly filling the wreath
          // (no hard circular crop so her lily crown & ribbon skirt breathe naturally!)
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(size * 0.045),
              child: AnimatedSwitcher(
                duration: context.motionDuration(
                  const Duration(milliseconds: 300),
                ),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                child: Image.asset(
                  heroAsset,
                  key: ValueKey(heroAsset),
                  fit: BoxFit.contain,
                  cacheWidth: 400,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
          // 4. Dainty jewelry clasp tucked neatly at bottom center of wreath
          // (never covers Nikki's dress, while keeping tap affordance unmistakable)
          Positioned(
            bottom: -3,
            child: _WreathJewelClasp(
              size: math.max(20, size * 0.18),
              enabled: enabled,
              running: widget.running,
              suspended: widget.suspended,
            ),
          ),
        ],
      ),
    );

    final body = Opacity(opacity: enabled ? 1.0 : 0.56, child: coreContent);

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        child: PressRegion(
          onTap: enabled ? widget.onTap : null,
          onHover: (value) => setState(() => _hovered = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(enabled: enabled, child: body),
        ),
      ),
    );
  }
}

class _WreathJewelClasp extends StatelessWidget {
  const _WreathJewelClasp({
    required this.size,
    required this.enabled,
    required this.running,
    required this.suspended,
  });

  final double size;
  final bool enabled;
  final bool running;
  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final colors = !enabled
        ? [palette.tone2, palette.tone]
        : suspended
        ? [palette.coral, const Color(0xFFE78D7F)]
        : running
        ? [palette.mint, const Color(0xFF6DD4AE)]
        : [palette.activePillStart, palette.activePillEnd];
    final fg = palette.isDark && !suspended && running
        ? const Color(0xFF0E2921)
        : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        border: Border.all(
          color: palette.isDark
              ? palette.champagneLight.withValues(alpha: 0.78)
              : const Color(0xFFFFFBF4),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.36),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: suspended
            ? GlyphIcon(
                AppGlyphs.wifiOff,
                size: size * 0.52,
                color: fg,
                fill: 1,
              )
            : TweenAnimationBuilder<double>(
                tween: Tween(end: running ? 1 : 0),
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutBack,
                builder: (_, progress, _) => GlyphIcon(
                  AppGlyphs.playPause(progress),
                  size: size * 0.50,
                  color: fg,
                  fill: 1,
                ),
              ),
      ),
    );
  }
}

/// Hand-crafted golden storybook botanical wreath with braided double rings,
/// curved symmetrical leaves, top 5-petal blossom crest, and orbiting Whimstars.
class _NikkiBotanicalWreathPainter extends CustomPainter {
  const _NikkiBotanicalWreathPainter({
    required this.phase,
    required this.goldColor,
    required this.goldLight,
    required this.accentColor,
    required this.isDark,
    required this.active,
    required this.hovered,
    this.focusRing,
  });

  final double phase;
  final Color goldColor;
  final Color goldLight;
  final Color accentColor;
  final bool isDark;
  final bool active;
  final bool hovered;
  final BorderSide? focusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4.0;
    final rect = Offset.zero & size;

    // 1. Subtle luminous golden shimmer aura ring when running
    if (active || hovered) {
      canvas.drawCircle(
        c,
        r - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..color = (active ? goldLight : accentColor).withValues(
            alpha: isDark ? 0.24 : 0.28,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }

    // 2. Soft frosted glass backing circle so Nikki reads crisply over any card
    canvas.drawCircle(
      c,
      r - 4.5,
      Paint()
        ..shader = RadialGradient(
          colors: isDark
              ? [
                  const Color(0x6649356E),
                  const Color(0x3D322352),
                  const Color(0x1825193D),
                ]
              : [
                  const Color(0xB8FFFDFE),
                  const Color(0x8CFDF1F7),
                  const Color(0x45F4EBF9),
                ],
        ).createShader(rect),
    );

    // 3. Outer scalloped baroque filigree gold vine ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2.1 : 1.75
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(phase * math.pi * 2),
        colors: [
          goldColor,
          goldLight,
          accentColor.withValues(alpha: active ? 0.85 : 0.55),
          goldLight,
          goldColor,
        ],
      ).createShader(rect);
    canvas.drawCircle(c, r, ringPaint);

    // 4. Inner fine braided pearl-gold ring
    canvas.drawCircle(
      c,
      r - 4.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..color = goldColor.withValues(alpha: isDark ? 0.58 : 0.62),
    );

    // 5. Delicate lace arcs flanking the outer wreath
    final lacePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = goldLight.withValues(alpha: isDark ? 0.60 : 0.82);
    const arcCount = 16;
    for (var i = 0; i < arcCount; i++) {
      final a = (i / arcCount) * math.pi * 2;
      final pt = Offset(c.dx + (r + 1.5) * math.cos(a), c.dy + (r + 1.5) * math.sin(a));
      canvas.drawCircle(pt, 1.35, Paint()..color = lacePaint.color);
    }

    // 6. Symmetrical golden botanical leaves curving up left & right wreath arcs
    final leafFill = Paint()
      ..color = goldLight.withValues(alpha: isDark ? 0.82 : 0.92);
    final leafStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = goldColor;
    final leafAngles = [-0.55, -0.22, 0.14, 0.48, 0.82];
    for (final side in [-1.0, 1.0]) {
      for (final degFrac in leafAngles) {
        final theta = (side > 0 ? 0.0 : math.pi) + side * degFrac;
        final pos = Offset(c.dx + r * math.cos(theta), c.dy + r * math.sin(theta));
        _drawLeaf(
          canvas,
          pos,
          theta + side * 0.42,
          active ? 6.8 : 5.8,
          leafFill,
          leafStroke,
        );
      }
    }

    // 7. Tiny 5-petal golden crown blossom at the top of the wreath
    _drawMiniBlossom(
      canvas,
      Offset(c.dx, c.dy - r),
      active ? 5.2 : 4.5,
      goldLight,
      goldColor,
    );

    // 8. Orbiting four-point Whimstar sparkles (gently drift when active)
    final starPhase = phase * math.pi * 2;
    final starAngles = [
      -math.pi * 0.78 + starPhase,
      -math.pi * 0.22 + starPhase,
      math.pi * 0.22 + starPhase,
      math.pi * 0.78 + starPhase,
    ];
    final starFill = Paint()..color = const Color(0xFFFFFBF0);
    final starEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = goldColor;
    for (var i = 0; i < starAngles.length; i++) {
      final a = starAngles[i];
      final dist = r + (i.isEven ? 3.2 : 1.5);
      final pt = Offset(c.dx + dist * math.cos(a), c.dy + dist * math.sin(a));
      _drawFourPointStar(canvas, pt, i.isEven ? 4.8 : 3.6, starFill, starEdge);
    }

    if (focusRing case final side?) {
      canvas.drawCircle(c, r + 5.0, side.toPaint());
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset base,
    double angle,
    double length,
    Paint fill,
    Paint stroke,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final w = length * 0.36;
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.45, -w, length, 0)
      ..quadraticBezierTo(length * 0.45, w, 0, 0)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
    canvas.restore();
  }

  void _drawMiniBlossom(
    Canvas canvas,
    Offset center,
    double r,
    Color petalColor,
    Color rimColor,
  ) {
    final fill = Paint()..color = const Color(0xFFFFF9F4);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = rimColor;
    for (var i = 0; i < 5; i++) {
      final a = (i / 5) * math.pi * 2 - math.pi / 2;
      final pc = Offset(
        center.dx + r * 0.62 * math.cos(a),
        center.dy + r * 0.62 * math.sin(a),
      );
      canvas.drawCircle(pc, r * 0.48, fill);
      canvas.drawCircle(pc, r * 0.48, rim);
    }
    canvas.drawCircle(center, r * 0.34, Paint()..color = petalColor);
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset c,
    double r,
    Paint fill,
    Paint stroke,
  ) {
    final inner = r * 0.34;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + inner * 0.5, c.dy - inner * 0.5, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + inner * 0.5, c.dy + inner * 0.5, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - inner * 0.5, c.dy + inner * 0.5, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - inner * 0.5, c.dy - inner * 0.5, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_NikkiBotanicalWreathPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.goldColor != goldColor ||
      oldDelegate.goldLight != goldLight ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isDark != isDark ||
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.focusRing != focusRing;
}
