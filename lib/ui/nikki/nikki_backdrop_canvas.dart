import 'package:fl_clash/common/common.dart';
import 'package:flutter/widgets.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

/// Single authoritative Miraland backdrop rendered behind the main app shell.
///
/// Automatically picks the 9:20 portrait canvas on vertical screens (covering
/// 19.5:9 to 20:9 cleanly inside the horizontal floral safe zone) and switches
/// to the 16:9 landscape canvas on landscape phones, tablets, and desktops so
/// portrait artwork is never stretched horizontally.
class NikkiBackdropCanvas extends StatelessWidget {
  const NikkiBackdropCanvas({super.key, this.opacity = 1.0});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape = constraints.maxWidth > constraints.maxHeight;
            final asset = switch ((palette.isDark, isLandscape)) {
              (false, false) => NikkiAssets.backdropPortraitLight,
              (true, false) => NikkiAssets.backdropPortraitDark,
              (false, true) => NikkiAssets.backdropLandscapeLight,
              (true, true) => NikkiAssets.backdropLandscapeDark,
            };
            final cacheWidth = isLandscape
                ? (system.isDesktop ? 1672 : 960)
                : 720;
            return Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: palette.isDark
                          ? const [
                              Color(0xFF171126),
                              Color(0xFF211738),
                              Color(0xFF1D2245),
                            ]
                          : const [
                              Color(0xFFFFF8FB),
                              Color(0xFFFBE9F3),
                              Color(0xFFEFE8FB),
                            ],
                    ),
                  ),
                ),
                Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    cacheWidth: cacheWidth,
                    gaplessPlayback: true,
                    filterQuality: system.isDesktop
                        ? FilterQuality.high
                        : FilterQuality.medium,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        palette.backdropTintTop,
                        palette.ambientVeil,
                        palette.backdropTintBottom,
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
