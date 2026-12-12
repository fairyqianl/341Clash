import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:prism_ui/prism_ui.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

/// Crisp L3 micro SVG icon (18–26dp) for dashboard card headers and action bars.
class NikkiMicroIcon extends StatelessWidget {
  const NikkiMicroIcon(
    this.asset, {
    super.key,
    this.size = 20,
    this.color,
  });

  final String asset;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color!, BlendMode.srcIn),
    );
  }
}

/// L2 medium die-cut white-outlined chibi Nikki sticker badge (36–56dp)
/// seated inside a delicate pastel glass halo for switches and status rows.
class NikkiStickerBadge extends StatelessWidget {
  const NikkiStickerBadge({
    super.key,
    required this.asset,
    required this.size,
    this.active = true,
  });

  final String asset;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.06),
      decoration: ShapeDecoration(
        color: active
            ? (palette.isDark ? palette.roseSoft : const Color(0xFFFDF1F7))
            : palette.tone2,
        shape: AppShape.circle.copyWith(
          side: BorderSide(
            color: active
                ? palette.champagne.withValues(alpha: palette.isDark ? 0.65 : 0.85)
                : palette.cardRimEnd.withValues(alpha: 0.45),
            width: active ? 1.25 : 0.9,
          ),
        ),
        shadows: active
            ? [
                BoxShadow(
                  color: palette.rose.withValues(
                    alpha: palette.isDark ? 0.28 : 0.18,
                  ),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : const [],
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: active ? 1.0 : 0.62,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          cacheWidth: 160,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

/// Dreamy flower-fairy Nikki companionship vignette placed gracefully beneath
/// sparse profile cards on ProfilesView so the lower canvas never feels like a
/// cold empty gray void.
class NikkiProfilesVignette extends StatelessWidget {
  const NikkiProfilesVignette({
    super.key,
    this.caption,
    this.compact = false,
  });

  final String? caption;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final artSize = compact ? 168.0 : 224.0;
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: artSize * 0.94,
                  height: artSize * 0.94,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        palette.rose.withValues(
                          alpha: palette.isDark ? 0.28 : 0.18,
                        ),
                        palette.champagneLight.withValues(
                          alpha: palette.isDark ? 0.12 : 0.16,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Opacity(
                  opacity: palette.isDark ? 0.94 : 0.98,
                  child: Image.asset(
                    NikkiAssets.sceneProfiles,
                    width: artSize,
                    height: artSize,
                    fit: BoxFit.contain,
                    cacheWidth: 480,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ],
            ),
            if (caption case final text?) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5.5,
                ),
                decoration: ShapeDecoration(
                  gradient: palette.jewelButtonGradient,
                  shape: AppShape.full.copyWith(
                    side: BorderSide(color: palette.cardRimMid, width: 1.0),
                  ),
                  shadows: [
                    BoxShadow(
                      color: palette.isDark
                          ? const Color(0x44080312)
                          : const Color(0x18B46D95),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Text(
                      '✦',
                      style: AppTextStyle.custom(
                        context,
                        size: 10,
                        leading: 10,
                      ).copyWith(color: palette.champagne),
                    ),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption1
                          .of(context, emphasized: true)
                          .copyWith(color: palette.inkSecondary),
                    ),
                    Text(
                      '✦',
                      style: AppTextStyle.custom(
                        context,
                        size: 10,
                        leading: 10,
                      ).copyWith(color: palette.champagne),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
