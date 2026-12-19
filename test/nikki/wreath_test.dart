import 'package:fl_clash/nikki/nikki_hero_medallion.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('the orbit repaints without rebuilding the wreath and stops', (
    tester,
  ) async {
    await tester.pumpWidget(
      TestApp(
        child: Center(
          child: NikkiHeroMedallion(
            size: 112,
            enabled: true,
            running: true,
            suspended: false,
            tooltip: 'Stop',
            onTap: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    final wreath = tester.renderObject<RenderCustomPaint>(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.painter.runtimeType.toString() ==
                '_NikkiBotanicalWreathPainter',
      ),
    );
    final initial = wreath.painter;
    final oldPaint = debugOnProfilePaint;
    final enabled = debugProfilePaintsEnabled;
    var paints = 0;
    var replacements = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (object) {
      if (identical(object, wreath)) paints++;
    };
    try {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (!identical(wreath.painter, initial)) replacements++;
      }
      expect(paints, 10);
      expect(replacements, 0);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      paints = 0;
      await tester.pump(const Duration(seconds: 1));
      expect(paints, 0);
    } finally {
      debugOnProfilePaint = oldPaint;
      debugProfilePaintsEnabled = enabled;
    }
  });
}
