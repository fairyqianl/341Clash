import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

/// Signature Miraland Hero centerpiece for the Dashboard status card.
///
/// Wraps the left-side flower-fairy Nikki (running / idle / suspended-error)
/// inside an ornate champagne-gold floral wreath ring with subtle starlight
/// animation when active, while preserving 100% of FlClash's accessibility,
/// tooltip, LiquidGlass, and ElasticPress interaction contracts.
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
    duration: const Duration(seconds: 24),
  );
  var _hovered = false;
  var _pressed = false;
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
    final glass = LiquidGlassScope.of(context);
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

    final medallionFill = !enabled
        ? palette.tone
        : widget.suspended
        ? palette.coralContainer.withValues(alpha: palette.isDark ? 0.85 : 0.92)
        : active
        ? (palette.isDark
              ? const Color(0xD9392754)
              : const Color(0xF0FFF8FC))
        : (palette.isDark
              ? const Color(0xCC312349)
              : const Color(0xEBFFF5FA));

    final ringColor = widget.suspended
        ? palette.coral
        : active
        ? palette.champagne
        : palette.champagne.withValues(alpha: palette.isDark ? 0.65 : 0.78);

    final coreContent = SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Soft luminous outer halo
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: auraColor.withValues(
                            alpha: active
                                ? (palette.isDark ? 0.40 : 0.30)
                                : (palette.isDark ? 0.24 : 0.18),
                          ),
                          blurRadius: active ? 22 : 14,
                          spreadRadius: active ? 1 : -2,
                        ),
                      ]
                    : const [],
              ),
            ),
          ),
          // Rotating champagne-gold botanical wreath & 4-point Whimstar sparkles
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _orbit,
              builder: (_, _) => CustomPaint(
                painter: _NikkiWreathRingPainter(
                  phase: _orbit.value,
                  fill: glass ? null : medallionFill,
                  ringColor: ringColor,
                  accentColor: auraColor,
                  active: active,
                  hovered: enabled && _hovered,
                  focusRing: _focused
                      ? focusRingSide(colorScheme, standsOff: true)
                      : null,
                ),
              ),
            ),
          ),
          // Flower-fairy Nikki centerpiece illustration (3 states)
          Padding(
            padding: EdgeInsets.all(size * 0.08),
            child: ClipOval(
              child: AnimatedSwitcher(
                duration: context.motionDuration(
                  const Duration(milliseconds: 280),
                ),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                child: Image.asset(
                  heroAsset,
                  key: ValueKey(heroAsset),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
          // Clear compact state cue badge at bottom-right so tap affordance is obvious
          Positioned(
            right: size * 0.01,
            bottom: size * 0.01,
            child: _MedallionActionBadge(
              size: math.max(22, size * 0.27),
              enabled: enabled,
              running: widget.running,
              suspended: widget.suspended,
            ),
          ),
        ],
      ),
    );

    final body = Opacity(
      opacity: enabled ? 1.0 : 0.56,
      child: glass
          ? LiquidGlass(
              style: LiquidGlassStyle.tinted(colorScheme, medallionFill),
              clipper: const _CircleClipper(),
              pressed: _pressed,
              child: coreContent,
            )
          : coreContent,
    );

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        child: PressRegion(
          onTap: enabled ? widget.onTap : null,
          onHover: (value) => setState(() => _hovered = value),
          onPressedChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(enabled: enabled, child: body),
        ),
      ),
    );
  }
}

class _MedallionActionBadge extends StatelessWidget {
  const _MedallionActionBadge({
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
    final bg = !enabled
        ? palette.tone2
        : suspended
        ? palette.coral
        : running
        ? palette.mint
        : palette.rose;
    final fg = palette.isDark && !suspended && running
        ? const Color(0xFF0E2921)
        : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: bg,
        shape: AppShape.circle.copyWith(
          side: BorderSide(
            color: palette.isDark
                ? const Color(0xE62A1F42)
                : const Color(0xF5FFFCFE),
            width: 2.0,
          ),
        ),
        shadows: [
          BoxShadow(
            color: bg.withValues(alpha: 0.35),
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
                duration: const Duration(milliseconds: 360),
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

class _NikkiWreathRingPainter extends CustomPainter {
  const _NikkiWreathRingPainter({
    required this.phase,
    required this.fill,
    required this.ringColor,
    required this.accentColor,
    required this.active,
    required this.hovered,
    this.focusRing,
  });

  final double phase;
  final Color? fill;
  final Color ringColor;
  final Color accentColor;
  final bool active;
  final bool hovered;
  final BorderSide? focusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    if (fill != null) {
      canvas.drawCircle(center, radius - 2.5, Paint()..color = fill!);
      if (hovered) {
        canvas.drawCircle(
          center,
          radius - 2.5,
          Paint()..color = accentColor.withValues(alpha: 0.08),
        );
      }
    }

    // Inner delicate pearl ring
    canvas.drawCircle(
      center,
      radius - 5.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = ringColor.withValues(alpha: active ? 0.52 : 0.32),
    );

    // Outer champagne-gold botanical ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2.0 : 1.5
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(phase * math.pi * 2),
        colors: [
          ringColor.withValues(alpha: 0.92),
          accentColor.withValues(alpha: active ? 0.78 : 0.45),
          ringColor.withValues(alpha: 0.95),
          const Color(0xFFFFF5DC).withValues(alpha: active ? 0.92 : 0.6),
          ringColor.withValues(alpha: 0.92),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawCircle(center, radius - 2.0, ringPaint);

    // 4 orbiting four-point Whimstar & pearl flower buds along the gold wreath
    final angle0 = phase * math.pi * 2 - math.pi / 4;
    final starPaint = Paint()..color = const Color(0xFFFFF7DF);
    final starRim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = ringColor;
    final pearlPaint = Paint()..color = ringColor.withValues(alpha: 0.82);

    for (var i = 0; i < 4; i++) {
      final a = angle0 + i * (math.pi / 2);
      final pt = Offset(
        center.dx + (radius - 2.0) * math.cos(a),
        center.dy + (radius - 2.0) * math.sin(a),
      );
      if (i.isEven) {
        _drawFourPointStar(canvas, pt, active ? 4.4 : 3.4, starPaint, starRim);
      } else {
        canvas.drawCircle(pt, active ? 2.3 : 1.9, pearlPaint);
      }
    }

    if (focusRing case final side?) {
      canvas.drawCircle(center, radius + 2.0, side.toPaint());
    }
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset c,
    double r,
    Paint fillPaint,
    Paint rimPaint,
  ) {
    final inner = r * 0.38;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + inner * 0.5, c.dy - inner * 0.5, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + inner * 0.5, c.dy + inner * 0.5, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - inner * 0.5, c.dy + inner * 0.5, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - inner * 0.5, c.dy - inner * 0.5, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, rimPaint);
  }

  @override
  bool shouldRepaint(_NikkiWreathRingPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.fill != fill ||
      oldDelegate.ringColor != ringColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.focusRing != focusRing;
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper();

  @override
  Path getClip(Size size) => Path()..addOval(Offset.zero & size);

  @override
  bool shouldReclip(_CircleClipper oldClipper) => false;
}
