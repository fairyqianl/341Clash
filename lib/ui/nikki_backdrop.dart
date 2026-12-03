import 'package:flutter/widgets.dart';

import 'nikki/nikki_backdrop_canvas.dart';

/// Backwards-compatible wrapper forwarding to [NikkiBackdropCanvas].
class NikkiBackdrop extends StatelessWidget {
  const NikkiBackdrop({super.key, this.opacity = 1.0});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    return NikkiBackdropCanvas(opacity: opacity);
  }
}
