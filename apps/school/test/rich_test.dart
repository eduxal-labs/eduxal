import 'package:eduxal_school/content/rich.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inline bold, italic and maths', () {
    final xs = parseInline(r'A tank holds **$2\frac{1}{2}$ litres** of *water* and 2 * 3 = 6, snake_case');
    expect(xs.whereType<Maths>().single.tex, r'2\frac{1}{2}');
    expect(xs.whereType<Words>().where((w) => w.bold).map((w) => w.text).join(), ' litres');
    expect(xs.whereType<Words>().where((w) => w.italic).single.text, 'water');
    expect(plainOf(xs), contains('2 * 3 = 6, snake_case'));
  });
  test('lists, tables and display maths', () {
    final ps = parseRich('Intro line\ncontinues\n\n- one\n- two \$x\$\n\n1. first\n2. second\n\n| a | b |\n|---|---|\n| 1 | \$y\$ |\n\n\$\$x^2\$\$');
    expect(ps.length, 5);
    expect((ps[0] as TextPara).inlines.length, 1);
    expect((ps[1] as ListPara).items.length, 2);
    expect((ps[2] as ListPara).ordered, true);
    expect((ps[3] as TablePara).rows.single.length, 2);
    expect((ps[4] as MathPara).tex, 'x^2');
  });
  test('emphasis closes before punctuation', () {
    final xs = parseInline('The bottom number is the *denominator*. And (_this_) too');
    expect(xs.whereType<Words>().where((w) => w.italic).map((w) => w.text).toList(), ['denominator', 'this']);
  });
  test('escapes', () {
    expect(plainOf(parseInline(r'costs \$5 and \*not bold\*')), r'costs $5 and *not bold*');
  });
}
