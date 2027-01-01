// Pictures (phone 390 and wide 1280, the app's real theme and fonts) of the person page: only when SHOTS names a folder
// (SHOTS=/some/folder flutter test test/people_shots_test.dart). They are not kept in the repository.
import 'package:eduxal_school/screens/office_a_people.dart' show PersonPage, personTabMemory;
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/people_school.dart';
import 'support/shell_kit.dart' show startShellTests;
import 'support/shots.dart';

void main() {
  const phone = Size(390, 844), wide = Size(1280, 800);
  testWidgets('pictures of the person page', (t) async {
    await startShellTests(t);
    await loadFonts(t);
    final s = await peopleSchool();
    final tabs = {
      teacher: ['overview', 'classes', 'timetable', 'work', 'departments', 'leave', 'pay', 'docs', 'access'],
      bursar: ['overview', 'duties', 'access'],
      guardian: ['overview', 'children', 'fees', 'notices', 'access'],
    };
    for (final e in tabs.entries) {
      for (final tab in e.value) {
        for (final (label, size) in [('phone', phone), ('wide', wide)]) {
          personTabMemory.clear();
          await shoot(t, s, PersonPage(user: e.key, tab: tab), size, 'person-${e.key.substring(22)}-$tab-$label');
          expect(t.takeException(), isNull, reason: '$tab $label');
        }
      }
    }
  });
}
