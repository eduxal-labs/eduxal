// Back inside a school returns to the screen you came from (Geek, Dec 20: Back from a page opened
// on the home screen landed on its parent section instead).
import 'package:eduxal_school/ui/section_history.dart';
import 'package:flutter_test/flutter_test.dart';

Spot at(String section, [String? area]) => (section: section, area: area);

void main() {
  test('a jump from Today to an Office area comes back to Today', () {
    final h = SectionHistory();
    h.jump(at('today'), at('office', 'fees'));
    expect(h.canGoBack, isTrue);
    expect(h.back(), at('today'));
    expect(h.canGoBack, isFalse); // the next Back leaves the school
  });

  test('Office grid -> area -> another area via a tile walks back one step at a time', () {
    final h = SectionHistory();
    h.jump(at('office'), at('office', 'people'));
    h.jump(at('office', 'people'), at('office', 'students'));
    expect(h.back(), at('office', 'people'));
    expect(h.back(), at('office'));
    expect(h.back(), isNull);
  });

  test('tapping a tab starts fresh', () {
    final h = SectionHistory();
    h.jump(at('today'), at('office', 'fees'));
    h.tab();
    expect(h.canGoBack, isFalse);
  });

  test('jumping to where you are adds nothing', () {
    final h = SectionHistory();
    h.jump(at('children'), at('children'));
    expect(h.canGoBack, isFalse);
  });

  test('going round in a loop does not pile up', () {
    final h = SectionHistory();
    h.jump(at('today'), at('office', 'fees'));
    h.jump(at('office', 'fees'), at('office', 'students'));
    h.jump(at('office', 'students'), at('today')); // a link back to Today
    expect(h.canGoBack, isFalse);
    expect(h.length, 0);
  });

  test('places you can no longer open are dropped', () {
    final h = SectionHistory();
    h.jump(at('today'), at('office', 'fees'));
    h.jump(at('office', 'fees'), at('office', 'health'));
    h.keepOnly((p) => p.area != 'fees');
    expect(h.back(), at('today'));
  });
}
