// The 48 swatches that classes, teachers, subjects and joint subjects are coloured with: the Console and the School app share them.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

void main() {
  test('48 different solid swatches; text on each of them can be read', () {
    expect(swatches.length, swatchCount);
    expect(swatchCount, 48);
    expect(swatches.toSet().length, 48);
    for (final c in swatches) {
      final on = onSwatch(c);
      final a = c.computeLuminance() + 0.05, b = on.computeLuminance() + 0.05;
      expect((a > b ? a / b : b / a), greaterThan(3.0), reason: 'contrast of $c');
    }
    expect(swatch(null), swatches.first);
    expect(swatch(99), swatches.last, reason: 'a number outside the grid is held inside it');
  });

  test('the colours handed out are twelve different hues first, then the next tone of each', () {
    final first = [for (var k = 0; k < 12; k++) swatchOrder(k)];
    expect({for (final i in first) i ~/ 4}.length, 12);
    expect(first.every((i) => i % 4 == 0), isTrue);
    expect({for (var k = 0; k < 48; k++) swatchOrder(k)}.length, 48, reason: 'every swatch comes once');
    expect(freeSwatch([swatchOrder(0), swatchOrder(1)]), swatchOrder(2));
    expect(freeSwatch(List.generate(48, (k) => swatchOrder(k))), isIn(List.generate(48, (k) => k)), reason: 'all taken: still an answer');
  });

  test('those who chose keep their colour; the others get a free one, the same every time', () {
    final out = effectiveColours([5, null, null, 5, null]);
    expect(out[0], 5);
    expect(out[3], 5);
    expect(out.toSet().length, greaterThanOrEqualTo(3));
    expect(effectiveColours([5, null, null, 5, null]), out);
    expect(effectiveColours([null, null, null]).toSet().length, 3);
  });

  testWidgets('the grid has 48 targets of at least 44 px, on a phone and wide, and a tap says which', (t) async {
    for (final size in [const Size(320, 640), const Size(1280, 800)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      int? picked;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: SwatchGrid(value: 3, onPicked: (i) => picked = i)),
          ),
        ),
      );
      final cells = find.byType(InkWell);
      expect(cells, findsNWidgets(48));
      for (final e in cells.evaluate().take(48)) {
        final box = e.renderObject! as RenderBox;
        expect(box.size.width, greaterThanOrEqualTo(44));
        expect(box.size.height, greaterThanOrEqualTo(44));
      }
      await t.ensureVisible(cells.at(7));
      await t.tap(cells.at(7));
      expect(picked, isNotNull);
      expect(t.takeException(), isNull);
    }
  });
}
