// Pictures of the new pages on a phone and a wide screen, for looking at (SHOTS=<folder> flutter test test/menus_shots_test.dart).
// Without SHOTS it only checks that each page draws without a fault. The pictures are never committed.
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

Future<void> go(WidgetTester t, String key) async {
  School.of(t.element(find.byType(Scaffold).first)).openSection(key);
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  const pages = <(String, String)>[
    ('home', 'today'),
    ('people-students', 'people.students'),
    ('people-staff', 'people.staff.subordinate'),
    ('people-teachers', 'people.staff.teachers'),
    ('people-guardians', 'people.guardians'),
    ('people-departments', 'people.departments'),
    ('roles-permissions', 'people.roles.permissions'),
    ('roles-assignments', 'people.roles.assignments'),
    ('admin-settings', 'admin.settings'),
    ('admin-health', 'admin.health'),
    ('admin-discipline', 'admin.discipline'),
    ('academics', 'academics'),
    ('academics-timetable', 'timetable'),
    ('finance-overview', 'finance.overview'),
    ('finance-pay', 'finance.pay'),
    ('notices', 'notices'),
    ('notices-sent', 'notices.sent'),
  ];
  for (final (label, size) in [('phone', const Size(390, 844)), ('phone320', const Size(320, 640)), ('wide', const Size(1280, 800))]) {
    shellTest('the owner on the staff: every new page ($label)', (t) async {
      final w = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);
      await pumpShell(t, schoolOf(w, full: true).id, size: size);
      for (final (name, key) in pages) {
        if (key != 'today') await go(t, key);
        expect(t.takeException(), isNull, reason: name);
        await snap(t, '$name-$label');
      }
    });
  }

  shellTest('a bursar, a teacher and a head: Finance and Notices', (t) async {
    for (final who in ['bursar', 'teacher', 'head']) {
      final w = whos.firstWhere((x) => x.name == who);
      for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
        await pumpShell(t, schoolOf(w, full: true).id, size: size);
        for (final key in who == 'head' ? ['notices.sent', 'people.staff', 'admin.settings'] : ['finance']) {
          await go(t, key);
          expect(t.takeException(), isNull);
          await snap(t, '$who-${key.replaceAll('.', '-')}-$label');
        }
      }
    }
  });
}
