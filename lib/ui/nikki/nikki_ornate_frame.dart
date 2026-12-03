import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'nikki_palette.dart';

/// Paints NikkiClash's signature storybook cartoon-jewel double glass frame:
/// - Soft top pearl specular glaze inside the glass
/// - Inner hairline white-pearl bevel rim
/// - Outer 135° metallic champagne-gold gradient border
/// - Optional delicate corner filigree curve + 4-point Whimstar glints
class NikkiOrnateFramePainter extends CustomPainter {
  const NikkiOrnateFramePainter({
    required this.radius,
    required this.palette,
    this.highlighted = false,
    this.ornateCorners = true,
    this.accentSide,
    this.strokeWidth = 1.35,
  });

  final double radius;
  final NikkiPalette palette;
  final bool highlighted;
  final bool ornateCorners;
  final BorderSide? accentSide;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(math.max(0, radius - strokeWidth / 2)),
    );

    // 1. Subtle pearlescent top specular sheen across the upper glass curve
    canvas.save();
    canvas.clipRRect(outer);
    final sheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.42);
    canvas.drawRect(
      sheenRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.specularTop.withValues(alpha: palette.isDark ? 0.14 : 0.34),
            const Color(0x00FFFFFF),
          ],
        ).createShader(sheenRect),
    );
    canvas.restore();

    // 2. Inner inset pearl-white hairline specular rim (jewel-box depth)
    final inner = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth + 1.35),
      Radius.circular(math.max(0, radius - strokeWidth - 1.35)),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.specularTop, palette.specularBottom],
        ).createShader(rect),
    );

    // 3. Outer 135° metallic champagne-gold (or rose-gold when selected) border
    final rimColors = highlighted
        ? [
            palette.rose.withValues(alpha: palette.isDark ? 0.85 : 0.78),
            palette.champagneLight,
            palette.rose.withValues(alpha: palette.isDark ? 0.78 : 0.70),
            palette.champagne,
          ]
        : [
            palette.cardRimStart,
            palette.cardRimMid,
            palette.cardRimEnd,
            palette.cardRimMid,
          ];
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? strokeWidth + 0.35 : strokeWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: rimColors,
        ).createShader(rect),
    );

    // 4. Optional subtle storybook Whimstar glints at top-right & bottom-left edges
    if (ornateCorners && size.width >= 120 && size.height >= 44) {
      final glintColor = highlighted ? palette.rose : palette.champagne;
      _drawTinyStar(
        canvas,
        Offset(size.width - 11, 10),
        3.0,
        glintColor.withValues(alpha: palette.isDark ? 0.52 : 0.44),
      );
      _drawTinyStar(
        canvas,
        Offset(11, size.height - 10),
        2.4,
        glintColor.withValues(alpha: palette.isDark ? 0.40 : 0.34),
      );
    }

    // 5. Optional semantic foreground outline (e.g. root-access highlight)
    if (accentSide case final side? when side != BorderSide.none) {
      canvas.drawRRect(outer, side.toPaint());
    }
  }

  static void _drawTinyStar(Canvas canvas, Offset c, double r, Color color) {
    final i = r * 0.34;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + i * 0.45, c.dy - i * 0.45, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + i * 0.45, c.dy + i * 0.45, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - i * 0.45, c.dy + i * 0.45, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - i * 0.45, c.dy - i * 0.45, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(NikkiOrnateFramePainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.palette != palette ||
      oldDelegate.highlighted != highlighted ||
      oldDelegate.ornateCorners != ornateCorners ||
      oldDelegate.accentSide != accentSide ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Frosted Miraland storybook glass container with real backdrop blur,
/// pearl/plum multi-stop gradient glaze, double metallic gold+specular frame,
/// and outer rose-plum ambient shadows that never muddy the translucent interior.
class NikkiGlassSurface extends StatelessWidget {
  const NikkiGlassSurface({
    super.key,
    required this.child,
    this.radius = 22.0,
    this.gradient,
    this.highlighted = false,
    this.ornateCorners = true,
    this.blurSigma = 10.0,
    this.shadows,
    this.accentSide,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final Gradient? gradient;
  final bool highlighted;
  final bool ornateCorners;
  final double blurSigma;
  final List<BoxShadow>? shadows;
  final BorderSide? accentSide;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final effectiveGradient =
        gradient ??
        (highlighted ? palette.cardSelectedGradient : palette.cardGlassGradient);
    final effectiveShadows = shadows ?? palette.cardShadows;
    final borderRadius = BorderRadius.circular(radius);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: effectiveGradient,
      ),
      child: CustomPaint(
        foregroundPainter: NikkiOrnateFramePainter(
          radius: radius,
          palette: palette,
          highlighted: highlighted,
          ornateCorners: ornateCorners,
          accentSide: accentSide,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );

    if (blurSigma > 0) {
      surface = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: surface,
        ),
      );
    } else {
      surface = ClipRRect(borderRadius: borderRadius, child: surface);
    }

    if (effectiveShadows.isEmpty) {
      return surface;
    }

    return CustomPaint(
      painter: _OutsideGlowShadowPainter(
        radius: radius,
        shadows: effectiveShadows,
      ),
      child: surface,
    );
  }
}

class _OutsideGlowShadowPainter extends CustomPainter {
  const _OutsideGlowShadowPainter({
    required this.radius,
    required this.shadows,
  });

  final double radius;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    var maxPad = 0.0;
    for (final s in shadows) {
      final pad = s.offset.distance + s.spreadRadius.abs() + s.blurRadius * 3 + 4;
      if (pad > maxPad) maxPad = pad;
    }
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final clipPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(maxPad))
      ..addRRect(rrect);
    canvas.save();
    canvas.clipPath(clipPath);
    for (final s in shadows) {
      final shadowRect = rect.shift(s.offset).inflate(s.spreadRadius);
      canvas.drawRRect(
        RRect.fromRectAndRadius(shadowRect, Radius.circular(radius)),
        s.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OutsideGlowShadowPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.shadows != shadows;
}

/// Frosted pearl-champagne circular jewel button for top AppBar actions on
/// NikkiClash screens (replaces stark opaque white/grey Material circles).
class NikkiJewelButton extends StatelessWidget {
  const NikkiJewelButton({
    super.key,
    required this.icon,
    this.tooltip,
    this.onPressed,
    this.selected = false,
    this.size = 40.0,
  });

  final Widget icon;
  final String? tooltip;
  final VoidCallback? onPressed;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final enabled = onPressed != null;
    final fg = selected
        ? palette.onActivePill
        : enabled
        ? palette.inkPrimary
        : palette.inkSecondary.withValues(alpha: 0.45);

    final circle = ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: selected
                ? palette.activePillGradient
                : palette.jewelButtonGradient,
          ),
          child: CustomPaint(
            foregroundPainter: NikkiOrnateFramePainter(
              radius: size / 2,
              palette: palette,
              highlighted: selected,
              ornateCorners: false,
              strokeWidth: 1.25,
            ),
            child: Center(
              child: IconTheme(
                data: IconThemeData(color: fg, size: 20),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: fg),
                  child: icon,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final button = CustomPaint(
      painter: _OutsideGlowShadowPainter(
        radius: size / 2,
        shadows: [
          BoxShadow(
            color: (palette.isDark
                    ? const Color(0x55080312)
                    : const Color(0x20B46E94)),
            offset: const Offset(0, 4),
            blurRadius: 12,
            spreadRadius: -2,
          ),
        ],
      ),
      child: PressRegion(
        onTap: onPressed,
        shape: AppShape.circle,
        child: ElasticPress(enabled: enabled, child: circle),
      ),
    );

    final semantic = Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: button,
    );

    if (tooltip == null || tooltip!.isEmpty) {
      return semantic;
    }
    return Tooltip(message: tooltip!, child: semantic);
  }
}

/// Paired frosted pearl-champagne pill housing 2 grouped AppBar actions
/// (e.g. Sync + Sort on ProfilesView) with a delicate vertical champagne divider.
class NikkiJewelButtonGroup extends StatelessWidget {
  const NikkiJewelButtonGroup({
    super.key,
    required this.children,
    this.height = 40.0,
  });

  final List<Widget> children;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final radius = height / 2;
    return CustomPaint(
      painter: _OutsideGlowShadowPainter(
        radius: radius,
        shadows: [
          BoxShadow(
            color: palette.isDark
                ? const Color(0x55080312)
                : const Color(0x20B46E94),
            offset: const Offset(0, 4),
            blurRadius: 12,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: palette.jewelButtonGradient,
            ),
            child: CustomPaint(
              foregroundPainter: NikkiOrnateFramePainter(
                radius: radius,
                palette: palette,
                ornateCorners: false,
                strokeWidth: 1.25,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 0.9,
                        height: height * 0.44,
                        color: palette.cardRimMid.withValues(alpha: 0.45),
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inner icon tap slot used inside [NikkiJewelButtonGroup].
class NikkiJewelGroupItem extends StatelessWidget {
  const NikkiJewelGroupItem({
    super.key,
    required this.icon,
    this.tooltip,
    this.onPressed,
    this.size = 40.0,
  });

  final Widget icon;
  final String? tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final enabled = onPressed != null;
    final fg = enabled
        ? palette.inkPrimary
        : palette.inkSecondary.withValues(alpha: 0.45);
    final item = PressRegion(
      onTap: onPressed,
      shape: AppShape.circle,
      child: ElasticPress(
        enabled: enabled,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: IconTheme(
              data: IconThemeData(color: fg, size: 20),
              child: icon,
            ),
          ),
        ),
      ),
    );
    final semantic = Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: item,
    );
    if (tooltip == null || tooltip!.isEmpty) {
      return semantic;
    }
    return Tooltip(message: tooltip!, child: semantic);
  }
}

/// Signature Miraland rose-champagne silky wave ribbon used on ProfilesCard
/// (both metered subscription progress & gentle local-config decoration) and
/// on selected ProfileItem cards.
class NikkiWavyRibbon extends StatelessWidget {
  const NikkiWavyRibbon({
    super.key,
    this.value,
    this.height = 28.0,
    this.warn = false,
    this.compact = false,
  });

  /// 0..1 fill ratio when showing subscription usage; `null` draws a serene
  /// decorative full-width pastel silk ribbon wave.
  final double? value;
  final double height;
  final bool warn;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _NikkiWavyRibbonPainter(
          value: value,
          palette: palette,
          warn: warn,
          compact: compact,
        ),
      ),
    );
  }
}

class _NikkiWavyRibbonPainter extends CustomPainter {
  const _NikkiWavyRibbonPainter({
    required this.value,
    required this.palette,
    required this.warn,
    required this.compact,
  });

  final double? value;
  final NikkiPalette palette;
  final bool warn;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final midY = size.height * 0.56;
    final amp = math.min(size.height * (compact ? 0.24 : 0.28), 6.2);
    const padX = 3.0;
    final usableW = size.width - padX * 2;
    final ratio = (value ?? 1.0).clamp(0.0, 1.0);
    final splitX = padX + usableW * ratio;

    // Gentle organic dual-harmonic silk wave
    double waveY(double t) =>
        midY -
        amp * math.sin(t * math.pi * 4.2 + 0.3) -
        amp * 0.28 * math.cos(t * math.pi * 2.1);

    // 1. Subtle track behind remaining portion (when metered)
    if (value != null && ratio < 0.99) {
      final track = Path();
      const steps = 48;
      for (var i = 0; i <= steps; i++) {
        final t = ratio + (1 - ratio) * (i / steps);
        final x = padX + usableW * t;
        final y = waveY(t);
        if (i == 0) {
          track.moveTo(x, y);
        } else {
          track.lineTo(x, y);
        }
      }
      canvas.drawPath(
        track,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 1.8 : 2.3
          ..strokeCap = StrokeCap.round
          ..color = palette.cardRimEnd.withValues(
            alpha: palette.isDark ? 0.34 : 0.55,
          ),
      );
    }

    // 2. Active silk ribbon curve + soft luminous gradient veil beneath it
    if (ratio > 0.01) {
      final line = Path();
      final area = Path();
      const steps = 64;
      for (var i = 0; i <= steps; i++) {
        final t = ratio * (i / steps);
        final x = padX + usableW * t;
        final y = waveY(t);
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
        ..lineTo(splitX, size.height)
        ..close();

      final startColor = warn ? palette.coral : palette.rose;
      final midColor = warn ? palette.coral : palette.champagneLight;
      final endColor = warn ? palette.coral : palette.champagne;

      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              startColor.withValues(alpha: palette.isDark ? 0.24 : 0.20),
              endColor.withValues(alpha: palette.isDark ? 0.08 : 0.06),
              const Color(0x00FFFFFF),
            ],
          ).createShader(Offset.zero & size),
      );

      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 2.2 : 2.8
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [startColor, midColor, endColor],
          ).createShader(Rect.fromLTRB(padX, 0, math.max(splitX, padX + 1), size.height)),
      );

      // Luminous end pearl bead
      if (value != null && ratio < 0.99) {
        final endPt = Offset(splitX, waveY(ratio));
        canvas.drawCircle(
          endPt,
          3.6,
          Paint()..color = palette.isDark ? palette.champagneLight : const Color(0xFFFFFDF8),
        );
        canvas.drawCircle(
          endPt,
          3.6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..color = startColor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_NikkiWavyRibbonPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.palette != palette ||
      oldDelegate.warn != warn ||
      oldDelegate.compact != compact;
}

/// Decorative glossy 5-petal sakura/lilac floral seal (used for US country
/// badge and profile selected check badge, matching the storybook mockups).
class NikkiFloralSeal extends StatelessWidget {
  const NikkiFloralSeal({
    super.key,
    required this.size,
    required this.child,
    this.tint,
    this.rotation = 0,
    this.focused = false,
  });

  final double size;
  final Widget child;
  final Color? tint;
  final double rotation;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final base = tint ?? (palette.isDark ? palette.lilacSoft : palette.lilacSoft);
    return CustomPaint(
      painter: _FivePetalSealPainter(
        baseColor: base,
        palette: palette,
        rotation: rotation,
        focused: focused,
      ),
      child: SizedBox.square(dimension: size, child: Center(child: child)),
    );
  }
}

Path _buildFivePetalPath() {
  const petals = 5;
  const samples = 90;
  final path = Path();
  for (var i = 0; i <= samples; i++) {
    final theta = (i / samples) * math.pi * 2 - math.pi / 2;
    final r = 0.415 + 0.072 * math.cos(petals * theta);
    final x = 0.5 + r * math.cos(theta);
    final y = 0.5 + r * math.sin(theta);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

final _fivePetalPath = _buildFivePetalPath();

class _FivePetalSealPainter extends CustomPainter {
  const _FivePetalSealPainter({
    required this.baseColor,
    required this.palette,
    required this.rotation,
    required this.focused,
  });

  final Color baseColor;
  final NikkiPalette palette;
  final double rotation;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(rotation);
    canvas.scale(size.width, size.height);
    canvas.translate(-0.5, -0.5);

    // Subtle shadow
    canvas.drawPath(
      _fivePetalPath.shift(const Offset(0, 0.035)),
      Paint()
        ..color = (palette.isDark
                ? const Color(0x55080312)
                : const Color(0x229C6EB8))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.05),
    );

    // 3D glossy pastel enamel radial fill
    final lightSpot = Color.lerp(baseColor, const Color(0xFFFFFFFF), palette.isDark ? 0.22 : 0.62)!;
    final deepEdge = Color.lerp(baseColor, palette.lilac, palette.isDark ? 0.35 : 0.28)!;
    canvas.drawPath(
      _fivePetalPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.35),
          radius: 0.92,
          colors: [lightSpot, baseColor, deepEdge],
        ).createShader(const Rect.fromLTWH(0, 0, 1, 1)),
    );

    // Crisp inner white specular glaze
    canvas.drawPath(
      _fivePetalPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 / size.width
        ..color = palette.specularTop.withValues(alpha: palette.isDark ? 0.35 : 0.72),
    );

    // Outer champagne-gold enamel rim
    canvas.drawPath(
      _fivePetalPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (focused ? 2.0 : 1.15) / size.width
        ..color = focused
            ? palette.rose
            : palette.champagne.withValues(alpha: palette.isDark ? 0.7 : 0.75),
    );
    canvas.restore();
    // Keep rect referenced cleanly
    assert(rect.width >= 0);
  }

  @override
  bool shouldRepaint(_FivePetalSealPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.palette != palette ||
      oldDelegate.rotation != rotation ||
      oldDelegate.focused != focused;
}

/// Decorative glossy glyph helper so AppBarActionButton replacements keep icons crisp.
class NikkiAppBarGlyph extends StatelessWidget {
  const NikkiAppBarGlyph(this.glyph, {super.key, this.size = 20});

  final Glyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? NikkiPalette.of(context).inkPrimary;
    return GlyphIcon(glyph, size: size, color: color);
  }
}
