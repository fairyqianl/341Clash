import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

class GroupActions extends StatelessWidget {
  const GroupActions({
    super.key,
    required this.isExpand,
    required this.unfold,
    required this.isDelayTesting,
    required this.groupType,
    this.path,
    required this.onScrollToSelected,
    required this.onDelayTest,
    required this.onToggle,
  });

  final bool isExpand;
  final Animation<double> unfold;
  final bool isDelayTesting;
  final String groupType;

  /// Shown in place of the type.
  final Widget? path;
  final VoidCallback onScrollToSelected;

  /// Null without a Core to test with.
  final VoidCallback? onDelayTest;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return TonalButtonTheme(
      size: TonalButtonSize.compact,
      child: Row(
        children: [
          if (isExpand)
            NikkiJewelButtonGroup(
              height: 32,
              children: [
                NikkiJewelGroupItem(
                  size: 32,
                  tooltip: context.appLocalizations.scrollToSelected,
                  onPressed: onScrollToSelected,
                  icon: GlyphIcon(
                    AppGlyphs.locate,
                    size: 16,
                    color: palette.inkPrimary,
                  ),
                ),
                NikkiJewelGroupItem(
                  size: 32,
                  tooltip: context.appLocalizations.delayTest,
                  onPressed: isDelayTesting ? null : onDelayTest,
                  icon: isDelayTesting
                      ? const ActivityIndicator(size: 16)
                      : GlyphIcon(
                          AppGlyphs.bolt,
                          size: 16,
                          color: palette.inkPrimary,
                        ),
                ),
              ],
            )
          else
            path ?? Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
              decoration: ShapeDecoration(
                shape: AppShape.all(12).copyWith(
                  side: BorderSide(
                    color: palette.cardRimMid.withValues(
                      alpha: palette.isDark ? 0.50 : 0.65,
                    ),
                    width: 0.9,
                  ),
                ),
                color: palette.isDark
                    ? palette.tone.withValues(alpha: 0.85)
                    : const Color(0xD6FCECF3),
              ),
              child: Text(
                groupType,
                style: AppTextStyle.caption2
                    .of(context, emphasized: true)
                    .copyWith(color: palette.inkSecondary),
              ),
            ),
          const SizedBox(width: 6),
          ElasticPress(
            child: IconButton(
              tooltip: isExpand
                  ? context.appLocalizations.showLess
                  : context.appLocalizations.showMore,
              onPressed: onToggle,
              icon: RotationTransition(
                turns: unfold.drive(UnfoldMotion.chevronTurns),
                child: GlyphIcon(
                  Glyphs.caretDown,
                  fill: 1,
                  color: palette.inkSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
