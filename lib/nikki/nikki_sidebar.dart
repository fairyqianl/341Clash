import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/nikki/icons.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/nikki/nikki.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:prism_ui/prism_ui.dart';

class NikkiNavigationSidebar extends StatelessWidget {
  const NikkiNavigationSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.expanded,
    required this.onSelected,
    this.onToggle,
    this.windowControls = Size.zero,
  });

  final List<NavigationItem> items;
  final int selectedIndex;
  final bool expanded;
  final ValueChanged<int> onSelected;
  final VoidCallback? onToggle;
  final Size windowControls;

  static const double _collapsedWidth = 72;
  static const double _expandedWidth = 204;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: width <= maxMobileWidth ? _collapsedWidth : _expandedWidth,
      ),
      child: _buildSidebar(context),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final topInset = math.max(padding.top, windowControls.height) + 12;
    final bottomInset = padding.bottom + 12;

    return FocusTraversalGroup(
      child: AnimatedContainer(
        duration: context.motionDuration(const Duration(milliseconds: 220)),
        curve: Curves.easeOutCubic,
        width: expanded ? _expandedWidth : _collapsedWidth,
        padding: EdgeInsets.fromLTRB(10, topInset, 10, bottomInset),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 6,
                      children: [
                        for (final (index, item) in items.indexed)
                          _SidebarItem(
                            item: item,
                            selected: index == selectedIndex,
                            expanded: expanded,
                            availableWidth: itemWidth,
                            onTap: () => onSelected(index),
                          ),
                      ],
                    ),
                  ),
                ),
                if (onToggle case final toggle?) ...[
                  const SizedBox(height: 8),
                  _SidebarToggleButton(
                    expanded: expanded,
                    availableWidth: itemWidth,
                    onTap: toggle,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

Widget _iconSlot({required bool showLabel, required Widget child}) {
  final icon = Center(child: child);
  return showLabel
      ? SizedBox(width: 52, child: icon)
      : Expanded(child: icon);
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.item,
    required this.selected,
    required this.expanded,
    required this.availableWidth,
    required this.onTap,
  });

  final NavigationItem item;
  final bool selected;
  final bool expanded;
  final double availableWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final label = item.label.label;
    final svgPath = NikkiIcons.navIconOf(item.label);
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

    final labelOpacity = ((availableWidth - 80.0) / 56.0).clamp(0.0, 1.0);
    final showLabel = availableWidth > 80.0;

    final tile = Semantics(
      button: true,
      selected: selected,
      label: label,
      child: PressRegion(
        onTap: onTap,
        shape: AppShape.lg,
        child: ElasticPress(
          child: ClipRSuperellipse(
            borderRadius: AppRadius.lg,
            child: AnimatedContainer(
              duration: context.motionDuration(
                const Duration(milliseconds: 220),
              ),
              curve: Curves.easeOutCubic,
              height: 46,
              decoration: ShapeDecoration(
                gradient: selected ? palette.activePillGradient : null,
                shape: AppShape.lg.copyWith(
                  side: selected
                      ? BorderSide(
                          color: palette.isDark
                              ? palette.champagneLight.withValues(alpha: 0.65)
                              : const Color(0xB8FFFFFF),
                          width: 1.0,
                        )
                      : BorderSide.none,
                ),
                shadows: selected
                    ? [
                        BoxShadow(
                          color: palette.rose.withValues(
                            alpha: palette.isDark ? 0.36 : 0.28,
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
                      height: 15,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: AppShape.full,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFFFFFFFF).withValues(
                                alpha: palette.isDark ? 0.24 : 0.40,
                              ),
                              const Color(0x00FFFFFF),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      _iconSlot(showLabel: showLabel, child: iconWidget),
                      if (showLabel)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 12),
                            child: Opacity(
                              opacity: labelOpacity,
                              child: Text(
                                label,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.subheadline
                                    .of(context, emphasized: selected)
                                    .copyWith(
                                      color: fg,
                                      height: 1.15,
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
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (expanded) {
      return tile;
    }
    return Tooltip(message: label, child: tile);
  }
}

class _SidebarToggleButton extends StatelessWidget {
  const _SidebarToggleButton({
    required this.expanded,
    required this.availableWidth,
    required this.onTap,
  });

  final bool expanded;
  final double availableWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final label = expanded
        ? context.appLocalizations.showLess
        : context.appLocalizations.showMore;
    final labelOpacity = ((availableWidth - 80.0) / 56.0).clamp(0.0, 1.0);
    final showLabel = availableWidth > 80.0;

    final button = Semantics(
      button: true,
      label: label,
      child: PressRegion(
        onTap: onTap,
        shape: AppShape.lg,
        child: ElasticPress(
          child: Container(
            height: 40,
            decoration: ShapeDecoration(
              gradient: palette.jewelButtonGradient,
              shape: AppShape.lg.copyWith(
                side: BorderSide(
                  color: palette.cardRimMid.withValues(
                    alpha: palette.isDark ? 0.55 : 0.72,
                  ),
                  width: 0.95,
                ),
              ),
            ),
            child: Row(
              children: [
                _iconSlot(
                  showLabel: showLabel,
                  child: GlyphIcon(
                    expanded
                        ? AppGlyphs.chevronBack
                        : AppGlyphs.chevronForward,
                    size: 16,
                    color: palette.inkSecondary,
                  ),
                ),
                if (showLabel)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: Opacity(
                        opacity: labelOpacity,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.footnote
                              .of(context, emphasized: true)
                              .copyWith(color: palette.inkSecondary),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (expanded) {
      return button;
    }
    return Tooltip(message: label, child: button);
  }
}
