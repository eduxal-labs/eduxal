// The person page opened the way a person gets there, by tapping through the menu: People > Staff > a teacher, a member of staff, and
// People > Guardians > a guardian; every tab opens; the page comes back on the tab it was left on; the system Back button returns.
import 'package:eduxal_school/people/person_facts.dart';
import 'package:eduxal_school/screens/office_a_people.dart' show PersonPage, personTabMemory;
import 'package:eduxal_school/ui/kit.dart' show Segments;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/shell_kit.dart';

Future<void> follow(WidgetTester t, String key) async {
  School.of(t.element(find.byType(Scaffold).first)).openSection(key);
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

const owner = Who('owner on the staff', owner: true, me: {'staff'}, dests: [], people: [], admin: [], finance: [], academics: []);

/// Opens each tab of the page by its name (a word, or an icon with a tooltip), and says which it opened.
Future<void> everyTab(WidgetTester t, List<String> names) async {
  final icons = find.byKey(const Key('person-tabs-icons'));
  for (final name in names) {
    final f = icons.evaluate().isNotEmpty ? find.descendant(of: icons, matching: find.byTooltip(name)) : find.descendant(of: find.byType(Segments<String>), matching: find.text(name));
    expect(f, findsOneWidget, reason: 'the tab $name');
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: name);
  }
}

void main() {
  setUp(personTabMemory.clear);
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('People > Staff > a teacher: the page with its tabs, each opens, and Back returns ($label)', (t) async {
      final s = schoolOf(owner, full: true);
      await pumpShell(t, s.id, size: size);
      await follow(t, 'staff');
      await t.tap(find.text('Teachers').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Teacher 1').first);
      await t.pumpAndSettle();
      expect(find.byType(PersonPage), findsOneWidget);
      expect(find.text('Teacher 1'), findsWidgets);
      await everyTab(t, ['Classes and subjects', 'Timetable', 'Work', 'Departments and specialties', 'Attendance and leave', 'Pay', 'Documents and ID', 'Roles and access', 'Overview']);
      await systemBack(t);
      expect(find.byType(PersonPage), findsNothing);
    });

    shellTest('People > Staff > somebody who does not teach: no teaching tabs ($label)', (t) async {
      final s = schoolOf(owner, full: true);
      await pumpShell(t, s.id, size: size);
      await follow(t, 'staff');
      await t.tap(find.text('Teacher 3').first);
      await t.pumpAndSettle();
      expect(find.byType(PersonPage), findsOneWidget);
      final icons = find.byKey(const Key('person-tabs-icons'));
      for (final gone in ['Classes and subjects', 'Timetable', 'Work']) {
        final f = icons.evaluate().isNotEmpty ? find.descendant(of: icons, matching: find.byTooltip(gone)) : find.descendant(of: find.byType(Segments<String>), matching: find.text(gone));
        expect(f, findsNothing, reason: gone);
      }
      await everyTab(t, ['Departments', 'Duties', 'Attendance and leave', 'Pay', 'Roles and access', 'Overview']);
    });

    shellTest('People > Guardians > a guardian: their own page, with their children, fees and notices ($label)', (t) async {
      final s = schoolOf(owner, full: true);
      await pumpShell(t, s.id, size: size);
      await follow(t, 'guardians');
      await t.tap(find.text('Guardian 1').first);
      await t.pumpAndSettle();
      expect(find.byType(PersonPage), findsOneWidget);
      await everyTab(t, ['Children', 'Fees and payments', 'Notices', 'Access', 'Overview']);
      await systemBack(t);
      expect(find.byType(PersonPage), findsNothing);
    });

    shellTest('the page comes back on the tab it was left on ($label)', (t) async {
      final s = schoolOf(owner, full: true);
      await pumpShell(t, s.id, size: size);
      await follow(t, 'staff');
      await t.tap(find.text('Teachers').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Teacher 1').first);
      await t.pumpAndSettle();
      await everyTab(t, ['Pay']);
      await systemBack(t);
      await follow(t, 'staff');
      await t.tap(find.text('Teachers').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Teacher 1').first);
      await t.pumpAndSettle();
      expect(personTabMemory.values, contains('pay'));
      expect(find.text('Basic pay'), findsOneWidget, reason: 'it is on Pay again');
    });
  }
}
