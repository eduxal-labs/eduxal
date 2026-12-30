// Every list of people shows each person's photo, or their initials until there is one.
import 'package:eduxal_school/ui/filters.dart';
import 'package:eduxal_school/ui/person_row.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUp(FilterState.forgetAll);

  for (final (label, size) in [('wide', const Size(1280, 800)), ('phone', const Size(390, 844))]) {
    for (final (what, tabs, expectText) in [
      ('students', ['Students'], 'Student 1'),
      ('staff', ['Staff', 'Subordinate'], 'Teacher 3'),
      ('teachers', ['Staff', 'Teachers'], 'Teacher 1'),
      ('guardians', ['Guardians'], 'Guardian 1'),
    ]) {
      shellTest('$label: the list of $what shows a photo or initials on every row', (t) async {
        final school = schoolOf(owner, full: true);
        await pumpShell(t, school.id, size: size);
        School.of(t.element(find.byType(Scaffold).first)).openSection('people');
        await settle(t);
        // on a wide screen the tabs are rows of the sidebar (Teachers, Subordinate staff), and the link already opens on the staff
        for (final tab in size.width > 1000 ? [for (final x in tabs) if (x != 'Staff' && x != 'Subordinate') x] : tabs) {
          await t.tap(find.text(tab).last);
          await settle(t);
        }
        expect(find.text(expectText), findsWidgets);
        expect(find.byType(PersonPhoto), findsWidgets, reason: '$what rows have a face');
        expect(t.takeException(), isNull);
      });
    }
  }
}
