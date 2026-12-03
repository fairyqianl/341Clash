import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// A quiet, non-interactive NikkiClash texture behind the live UI.
///
/// The centre of both supplied/generated assets is deliberately left open so
/// cards, charts, and text remain the visual priority. The page surface above
/// it is translucent only at the shell boundary; individual feature pages
/// retain their existing opaque cards and controls.
class NikkiBackdrop extends StatelessWidget {
  const NikkiBackdrop({super.key, this.opacity = 0.12});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    final isDark = context.colorScheme.brightness == Brightness.dark;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Opacity(
          opacity: opacity,
          child: Image.asset(
            isDark
                ? 'assets/images/nikki/nikki_backdrop_dark.png'
                : 'assets/images/nikki/nikki_backdrop_light.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.low,
          ),
        ),
      ),
    );
  }
}
