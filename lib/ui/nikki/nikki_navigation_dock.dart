import 'dart:ui' show ImageFilter;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:prism_ui/prism_ui.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

/// Pearlescent cream-glass / smoked-plum floating bottom navigation capsule
/// with champagne-gold hairline border, blush-gold active halo pill, and
/// custom Nikki vector navigation motifs.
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
    final capsuleShape = AppShape.full;

    final capsule = ClipPath(
      clipper: ShapeBorderClipper(
        shape: capsuleShape,
        textDirection: Directionality.of(context),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(5),
          decoration: ShapeDecoration(
            color: palette.dockFill,
            shape: capsuleShape.copyWith(
              side: BorderSide(color: palette.dockRim, width: 1.0),
            ),
          ),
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

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding + 10),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: capsuleShape,
          shadows: palette.dockShadows,
        ),
        child: capsule,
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
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.dockFill,
            border: Border(top: BorderSide(color: palette.dockRim, width: 0.9)),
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
    final fg = selected ? palette.onActivePill : palette.inkSecondary;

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
            decoration: ShapeDecoration(
              gradient: selected ? palette.activePillGradient : null,
              shape: AppShape.full,
              shadows: selected
                  ? [
                      BoxShadow(
                        color: palette.rose.withValues(
                          alpha: palette.isDark ? 0.34 : 0.28,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: Column(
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
                      .copyWith(color: fg, height: 1.1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
