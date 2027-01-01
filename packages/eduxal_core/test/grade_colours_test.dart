// The colour of a grade: the chosen swatch, or one worked out from its place in the scale.
import 'package:eduxal_core/eduxal_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

double _dist(Color a, Color b) {
  final x = HSLColor.fromColor(a), y = HSLColor.fromColor(b);
  final dh = (x.hue - y.hue).abs();
  return (dh > 180 ? 360 - dh : dh) / 180 + (x.lightness - y.lightness).abs();
}

const letters = ['A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'C-', 'D+', 'D', 'D-', 'E'];
const cbc = ['EE1', 'EE2', 'ME1', 'ME2', 'AE1', 'AE2', 'BE1', 'BE2'];

void main() {
  test('the bands of labels', () {
    expect(gradeBand('A-'), 'A');
    expect(gradeBand('ee2'), 'EE');
    expect(gradeBand('7'), '7');
    expect(gradeBand('Distinction'), 'DISTINCTION');
  });

  test('the best grade is green, the worst red, and they are clearly apart', () {
    for (final labels in [letters, cbc, ['Pass', 'Fail'], ['1', '2', '3', '4', '5', '6', '7', '8', '9'], ['A', 'B', 'C', 'D', 'E']]) {
      final s = suggestedGradeColours(labels);
      expect(s.length, labels.length);
      expect(s.every((i) => i >= 0 && i < swatchCount), isTrue);
      expect(s.first ~/ 4, 4, reason: 'green: $labels');
      expect(s.last ~/ 4, 0, reason: 'red: $labels');
      expect(_dist(swatch(s.first), swatch(s.last)), greaterThan(0.6));
    }
  });

  test('grades of one letter or one band stay in one family, and neighbours of different bands do not', () {
    final s = suggestedGradeColours(letters);
    expect(s[0] ~/ 4, s[1] ~/ 4, reason: 'A and A-');
    expect(s[0], isNot(s[1]));
    expect(s[2] ~/ 4, s[3] ~/ 4);
    expect(s[3] ~/ 4, s[4] ~/ 4);
    expect(s[1] ~/ 4, isNot(s[2] ~/ 4));
    final c = suggestedGradeColours(cbc);
    for (var i = 0; i < 8; i += 2) {
      expect(c[i] ~/ 4, c[i + 1] ~/ 4, reason: '${cbc[i]} and ${cbc[i + 1]}');
      expect(c[i], isNot(c[i + 1]));
    }
    expect({for (var i = 0; i < 8; i += 2) c[i] ~/ 4}.length, 4, reason: 'four bands, four colours');
  });

  test('a scale with many different grades gets twelve different tints along the line', () {
    final s = suggestedGradeColours([for (var i = 1; i <= 12; i++) '$i']);
    expect(s.toSet().length, 12);
    expect(s.first ~/ 4, 4);
    expect(s.last ~/ 4, 0);
  });

  test('always the same answer; none for an empty scale; one grade is green', () {
    expect(suggestedGradeColours(letters), suggestedGradeColours(List.of(letters)));
    expect(suggestedGradeColours([]), isEmpty);
    expect(suggestedGradeColours(['Pass']).single ~/ 4, 4);
    expect(suggestedGradeColours(['A', 'A', 'A', 'A', 'A', 'A']).length, 6, reason: 'more in a band than tones is fine');
  });

  test('a chosen colour stands; a colour outside the grid is ignored; the others come from their place', () {
    final s = gradeSwatches(['A', 'B', 'C'], [3, null, 99]);
    final guess = suggestedGradeColours(['A', 'B', 'C']);
    expect(s, [3, guess[1], guess[2]]);
    final g = GradeColours(['A', 'B', 'C'], [3, null, null]);
    expect(g.swatchOf('a'), 3, reason: 'capitals do not matter');
    expect(g.swatchOf(' B '), guess[1]);
    expect(g.swatchOf('Z'), isNull);
    expect(g.knows('C'), isTrue);
    expect(g.colourOf('Z'), GradeColours.none);
    expect(GradeColours.empty().swatchOf('A'), isNull);
  });

  test('every colour the suggestions use can be read with its label, on screen and on paper', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final labels in [letters, cbc, [for (var i = 1; i <= 12; i++) '$i']]) {
      for (final i in suggestedGradeColours(labels)) {
        final a = gradeScreenColours(i), p = gradePrintColours(i);
        expect(contrast(a.fill, a.ink), greaterThan(3.0), reason: 'screen $i');
        expect(contrast(p.fill, p.ink), greaterThan(7.0), reason: 'paper $i');
      }
    }
  });

  testWidgets('the chip writes the grade, in its colour, and stays small', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              GradeChip('A-', swatchNumber: 18),
              GradeChip('EE1', swatchNumber: 17, small: true),
              GradeChip('B', swatchNumber: 22, print: true),
              GradeChip('C'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('A-'), findsOneWidget);
    expect(find.bySemanticsLabel('Grade EE1'), findsOneWidget);
    expect(t.getSize(find.text('A-')).height, lessThan(24));
    final box = t.widget<Container>(find.ancestor(of: find.text('A-'), matching: find.byType(Container)).first).decoration as BoxDecoration;
    expect(box.color, swatch(18));
  });
}
