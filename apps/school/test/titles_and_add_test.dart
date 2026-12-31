// Pages inside a menu (Library, Boarding, Laboratories ...) have no title and no wordy button: the add button is a floating icon button on
// phones and an icon button at the far right of the tabs row on wide screens, never in the right corner of the tabs on a phone.
import 'package:eduxal_core/eduxal_core.dart' show ExFab;
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'package:eduxal_school/data/ids.dart' show hexOf;
import 'package:eduxal_school/screens/academics.dart' show openTerm;
import 'package:eduxal_school/screens/children_data.dart' show Term;
import 'package:eduxal_school/screens/home_board.dart' show MiniRow;
import 'package:eduxal_school/sync/school.dart';

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const owner = Who('owner', owner: true, me: {'staff'}, boarding: true, dests: [], people: [], admin: [], finance: [], academics: []);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

/// Something in the list, so the page shows its list (an empty page has its own +).
void withRows(SchoolSync school, String key) {
  final now = DateTime.now().millisecondsSinceEpoch;
  switch (key) {
    case 'library':
      insertRow(school.db, 'books', {'id': idOf(900), 'title': 'Atlas', 'created': now});
    case 'boarding':
      insertRow(school.db, 'houses', {'id': idOf(901), 'name': 'Blue House', 'gender': 0, 'created': now});
    case 'labs':
      insertRow(school.db, 'labs', {'id': idOf(902), 'name': 'Physics lab', 'created': now});
  }
  school.db.touch({'books', 'houses', 'labs'});
}

void main() {
  shellTest('Notices > Sent and a term > Grades (wide): the add button is in the row of the tabs, not on a row of its own', (t) async {
    final school = schoolOf(owner, full: true);
    await pumpShell(t, school.id, size: const Size(1280, 720));
    School.of(t.element(find.byType(Scaffold).first)).openSection('notices.sent');
    await settle(t);
    await snap(t, 'wide-notices-sent');
    expect(t.getCenter(find.byTooltip('Write')).dy, closeTo(t.getCenter(find.text('Sent').last).dy, 12));
    final term = school.db.first('SELECT * FROM terms ORDER BY starts DESC LIMIT 1')!;
    openTerm(t.element(find.byType(Scaffold).first), Term(hexOf(term['id']), term['name'] as String, term['starts'] as int, term['ends'] as int), section: 'grades');
    await settle(t);
    await snap(t, 'wide-term-grades');
    expect(t.getCenter(find.byTooltip('Add a grade').last).dy, closeTo(t.getCenter(find.text('Exams').last).dy, 12));
    expect(t.takeException(), isNull);
  });

  shellTest('Boarding on a phone with four numbers: one low strip that scrolls sideways', (t) async {
    final school = schoolOf(owner, full: true);
    withRows(school, 'boarding');
    school.db.execute('UPDATE students SET lodging = 1');
    school.db.touch({'students'});
    await pumpShell(t, school.id, size: const Size(390, 844));
    School.of(t.element(find.byType(Scaffold).first)).openSection('boarding');
    await settle(t);
    await snap(t, 'phone-boarding-four');
    expect(find.text('Boarders with no bed'), findsOneWidget);
    expect(t.getSize(find.byType(MiniRow)).height, lessThanOrEqualTo(120));
    expect(t.takeException(), isNull);
  });

  for (final key in ['library', 'boarding', 'labs']) {
    shellTest('$key on a wide screen: no title, no wordy button, an icon + at the far right of the tabs row', (t) async {
      final school = schoolOf(owner, full: true);
      withRows(school, key);
      await pumpShell(t, school.id, size: const Size(1280, 720));
      School.of(t.element(find.byType(Scaffold).first)).openSection(key);
      await settle(t);
      await snap(t, 'wide-$key');
      final title = {'library': 'Library', 'boarding': 'Boarding', 'labs': 'Laboratories'}[key]!;
      // the sidebar names the place; the page does not say it again as a heading
      expect(find.descendant(of: find.byType(Scaffold).last, matching: find.text(title)), findsOneWidget, reason: 'only the sidebar row');
      expect(find.widgetWithText(FilledButton, 'Add a book'), findsNothing);
      final add = find.byWidgetPredicate((w) => w is Tooltip && (w.message ?? '').toLowerCase().startsWith('add'));
      expect(add, findsWidgets);
      final r = t.getRect(add.first);
      expect(r.right, greaterThan(1280 - 80), reason: 'at the far right');
      expect(r.top, lessThan(160), reason: 'in the tabs row at the top');
      expect(find.byType(ExFab), findsNothing);
      expect(t.takeException(), isNull);
    });

    shellTest('$key on a phone: a floating + and nothing in the right corner of the tabs', (t) async {
      final school = schoolOf(owner, full: true);
      withRows(school, key);
      await pumpShell(t, school.id, size: const Size(390, 844));
      School.of(t.element(find.byType(Scaffold).first)).openSection(key);
      await settle(t);
      await snap(t, 'phone-$key');
      expect(find.byType(ExFab), findsOneWidget);
      final fab = t.getRect(find.byType(ExFab));
      expect(fab.bottom, greaterThan(844 - 200), reason: 'at the bottom');
      expect(fab.right, greaterThan(390 - 40), reason: 'at the right');
      final add = find.byWidgetPredicate((w) => w is Tooltip && (w.message ?? '').toLowerCase().startsWith('add') && w.child is! FloatingActionButton);
      for (final a in add.evaluate()) {
        expect(t.getRect(find.byWidget(a.widget)).top, greaterThan(200), reason: 'no add button up with the tabs');
      }
      expect(t.takeException(), isNull);
    });
  }
}
