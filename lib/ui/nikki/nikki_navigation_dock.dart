import 'dart:ui' show ImageFilter;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:prism_ui/prism_ui.dart';

import 'nikki_assets.dart';
import 'nikki_ornate_frame.dart';
import 'nikki_palette.dart';

/// Liquid pearl-glass / twilight-plum floating bottom navigation capsule
/// with champagne-gold double rim, crisp top glass specular reflection, and
/// a 3D rose-peach-champagne gemstone active pillow.
class NikkiNavigationDock extends StatelessWidget {
  const NikkiNavigationDock({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    const dockHeight = 64.0;
    const radius = dockHeight / 2;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding + 10),
      child: NikkiGlassSurface(
        radius: radius,
        blurSigma: 16,
        ornateCorners: false,
        shadows: palette.dockShadows,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: palette.isDark
              ? const [Color(0xD8352554), Color(0xCC24193D)]
              : const [Color(0xE0FFFDFE), Color(0xCCFBF0F7)],
        ),
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: dockHeight - 10,
          child: Row(
            children: [
              for (final (index, item) in items.indexed)
                Expanded(
                  child: _DockItem(
                    item: item,
                    selected: index == selectedIndex,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Docked (full-width) pearlescent bottom bar when the user disables
/// floatingNavigationBar in Theme settings.
class NikkiNavigationBar extends StatelessWidget {
  const NikkiNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.dockFill,
            border: Border(top: BorderSide(color: palette.dockRim, width: 1.0)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(10, 6, 10, bottomPadding + 6),
            child: SizedBox(
              height: 54,
              child: Row(
                children: [
                  for (final (index, item) in items.indexed)
                    Expanded(
                      child: _DockItem(
                        item: item,
                        selected: index == selectedIndex,
                        onTap: () => onSelected(index),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavigationItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final label = item.label.label;
    final svgPath = NikkiAssets.navIconOf(item.label);
    final fg = selected
        ? (palette.isDark ? const Color(0xFFFFFAF4) : const Color(0xFFFFFFFF))
        : palette.inkSecondary;

    final iconWidget = svgPath != null
        ? SvgPicture.asset(
            svgPath,
            width: 22,
            height: 22,
            excludeFromSemantics: true,
            colorFilter: ColorFilter.mode(fg, BlendMode.srcIn),
          )
        : GlyphIcon(
            item.glyph,
            size: 22,
            color: fg,
            fill: selected ? 1 : 0,
          );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: PressRegion(
        onTap: onTap,
        shape: AppShape.full,
        child: ElasticPress(
          child: AnimatedContainer(
            duration: context.motionDuration(const Duration(milliseconds: 240)),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(27),
              gradient: selected ? palette.activePillGradient : null,
              border: selected
                  ? Border.all(
                      color: palette.isDark
                          ? palette.champagneLight.withValues(alpha: 0.65)
                          : const Color(0xB8FFFFFF),
                      width: 1.0,
                    )
                  : null,
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: palette.rose.withValues(
                          alpha: palette.isDark ? 0.40 : 0.34,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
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
                    left: 10,
                    right: 10,
                    height: 16,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFFFFFFFF).withValues(
                              alpha: palette.isDark ? 0.28 : 0.42,
                            ),
                            const Color(0x00FFFFFF),
                          ],
                        ),
                      ),
                    ),
                  ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 2,
                  children: [
                    iconWidget,
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption2
                          .of(context, emphasized: selected)
                          .copyWith(
                            color: fg,
                            height: 1.1,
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
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
