// Fees as a list of sections, waivers by kind and by how long they last, a structure that goes to chosen students, the fees a new
// student may take, requests from a part of the school, the Finance settings and the desktop sidebar.
import 'package:eduxal_core/eduxal_core.dart' show ExSwitch;
import 'dart:ui' show PointerDeviceKind;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/area_requests.dart';
import 'package:eduxal_school/screens/fees_optional.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_core/eduxal_core.dart' show readTimes;
import 'package:eduxal_school/screens/office_a_students.dart' show OptionalFeesCard;
import 'package:eduxal_school/timetable/setup_page.dart' show SetupPage;
import 'package:eduxal_school/screens/office_b_common.dart' show StudentHit;
import 'package:eduxal_school/screens/office_b_fees.dart';
import 'package:eduxal_school/screens/office_fees.dart';
import 'package:eduxal_school/screens/office_people.dart' show rolesOf, teachesOf;
import 'package:eduxal_school/screens/records_library.dart';
import 'package:eduxal_school/settings/settings_place.dart';
import 'package:eduxal_school/screens/people_tabs.dart';
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/screens/waiver_new.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/page_name.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart';

const _day = 86400000;

/// Two grades with a student each; tuition (required) is published, the bus (not required) is a draft.
Future<SchoolCtx> school() async {
  final s = await memorySchool(test: false);
  final now = DateTime.now().millisecondsSinceEpoch, year = DateTime.now().year;
  insertRow(s.db, 'curriculums', {'id': idOf(1), 'name': 'CBC'});
  for (final (i, g) in ['Grade 1', 'Grade 2'].indexed) {
    insertRow(s.db, 'grades', {'id': idOf(10 + i), 'curriculum': idOf(1), 'name': g, 'position': i});
    insertRow(s.db, 'streams', {'id': idOf(20 + i), 'grade': idOf(10 + i), 'name': 'Blue', 'year': year, 'created': now, 'updated': now});
    insertRow(s.db, 'students', {'id': idOf(40 + i), 'name': ['Amina Wanjiru', 'Brian Otieno'][i], 'number': 1 + i, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'placements', {'stream': idOf(20 + i), 'student': idOf(40 + i), 'joined': now});
  }
  insertRow(s.db, 'terms', {'id': idOf(30), 'year': year, 'number': 1, 'name': 'Term 1', 'starts': now - _day, 'ends': now + _day * 60});
  for (final (id, name, status, optional) in [(50, 'Tuition', 1, 0), (51, 'Bus', 0, 1)]) {
    insertRow(s.db, 'structures', {'id': idOf(id), 'name': name, 'term': idOf(30), 'year': year, 'whole': 0, 'needs': 0, 'resource': 1, 'object': idOf(10), 'due': now, 'status': status, 'created': now, 'updated': now});
    insertRow(s.db, 'fees', {'id': idOf(id + 10), 'structure': idOf(id), 'name': name, 'amount': 400000, 'optional': optional, 'position': 0});
  }
  return s;
}

Future<void> rest(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

void main() {
  for (final (label, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 900))]) {
    testWidgets('Fees lists its sections, and each opens on its own ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const FinanceScreen(tab: 'fees'), size: size);
      expect(find.text('Fees and payments'), findsNothing);
      expect(financeTabs(s.access), contains('fees'));
      for (final (key, name) in [('todo', 'Pending'), ('payments', 'Payments'), ('owing', 'Invoices'), ('waivers', 'Waivers'), ('structures', 'Structures')]) {
        expect(find.text(name), findsWidgets, reason: name); // Payments and Structures are also places of Finance
        await t.ensureVisible(find.byKey(ValueKey('fees-$key')));
        await t.tap(find.byKey(ValueKey('fees-$key')));
        await t.pumpAndSettle();
        expect(find.byType(FeesArea), findsOneWidget, reason: name);
        expect(t.takeException(), isNull, reason: name);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
      }
      await rest(t);
    });

    testWidgets('a waiver is made on one page, for several students, without a reason ($label)', (t) async {
      final s = await school();
      final year = DateTime.now().year;
      await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => go(c, NewWaiverPage(student: StudentHit(hexOf(idOf(40)), 'Amina Wanjiru', 1, 'Grade 1 Blue'), term: hexOf(idOf(30)))), child: const Text('open'))), size: size);
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.enterText(find.byType(TextFormField).first, '25');
      await t.ensureVisible(find.text('This term only'));
      await t.tap(find.text('This term only'));
      await t.pumpAndSettle();
      await t.tap(find.text('2 years').last);
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('waiver-add-student')));
      await t.tap(find.byKey(const Key('waiver-add-student')));
      await t.pumpAndSettle();
      expect(find.text('Amina Wanjiru'), findsOneWidget, reason: 'who is on it is not offered again');
      await t.tap(find.text('Brian Otieno'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Create'));
      await t.pumpAndSettle();
      await t.tap(find.text('Create'));
      await t.pumpAndSettle();
      final rows = s.db.select('SELECT * FROM waivers ORDER BY student');
      expect([for (final w in rows) (w['percent'], w['reason'], w['last'], w['ends'])], [(25, '', year + 1, null), (25, '', year + 1, null)]);
      expect(waiverLasts(s.db, rows.first), 'Years $year to ${year + 1}');
      await rest(t);
    });

    testWidgets('waivers show by kind, with how long each lasts ($label)', (t) async {
      final s = await school();
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'waivers', {'id': idOf(70), 'student': idOf(40), 'kind': 2, 'percent': 50, 'starts': idOf(30), 'ends': idOf(30), 'staff': idOf(9), 'created': now});
      insertRow(s.db, 'waivers', {'id': idOf(71), 'student': idOf(41), 'kind': 0, 'amount': 100000, 'starts': idOf(30), 'created': now});
      await pumpPage(t, s, const FeesArea(tab: 'waivers', only: true), size: size);
      expect(find.textContaining('Term 1 only'), findsOneWidget);
      expect(find.textContaining('Until removed'), findsOneWidget);
      expect(find.text('Amina Wanjiru'), findsOneWidget);
      expect(find.text('Brian Otieno'), findsOneWidget);
      expect(find.textContaining(RegExp('bursary', caseSensitive: false)), findsWidgets);
      expect(t.takeException(), isNull);
      await rest(t);
    });

    testWidgets('one that is not required is published to the students chosen ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, StructurePage(id: hexOf(idOf(51))), size: size);
      expect(t.takeException(), isNull);
      await t.tap(find.text('Publish').first);
      await t.pumpAndSettle();
      expect(pageNamed('Who gets it?'), findsWidgets);
      expect(find.text('Brian Otieno'), findsNothing, reason: 'not in Grade 1');
      await t.tap(find.text('Amina Wanjiru'));
      await t.pumpAndSettle();
      expect(find.textContaining('1 chosen'), findsOneWidget);
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
      expect(find.textContaining('An invoice is made for 1 student'), findsOneWidget);
      await t.tap(find.text('Publish').last);
      await t.pumpAndSettle();
      expect(s.db.value('SELECT status FROM structures WHERE id = ?', [idOf(51)]), 1);
      expect(takers(s.db, idOf(51)), {hexOf(idOf(40))});
      expect([for (final f in optionalFees(s.db, hexOf(idOf(20)))) f.name], ['Bus'], reason: 'offered to a new student of the grade');
      expect(optionalFees(s.db, hexOf(idOf(21))), isEmpty);
      await rest(t);
    });

    testWidgets('the library asks finance ($label)', (t) async {
      final s = await school();
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(s.db, 'purchases', {'id': idOf(80), 'number': 7, 'title': 'New shelves', 'area': 'library', 'status': 1, 'requester': idOf(9), 'total': 90000, 'created': now, 'updated': now});
      insertRow(s.db, 'purchases', {'id': idOf(81), 'number': 8, 'title': 'Pots', 'area': 'kitchen', 'status': 1, 'requester': idOf(9), 'total': 90000, 'created': now, 'updated': now});
      await pumpPage(t, s, const LibraryPage(), size: size);
      await t.ensureVisible(find.text('Requests'));
      await t.tap(find.text('Requests'));
      await t.pumpAndSettle();
      expect(find.byType(AreaRequests), findsOneWidget);
      expect(find.text('7 · New shelves'), findsOneWidget);
      expect(find.textContaining('Pots'), findsNothing);
      expect(find.byTooltip('New request'), findsOneWidget);
      expect(t.takeException(), isNull);
      await rest(t);
    });

    testWidgets('the settings of the school have Finance and the time zone, and People has its tabs ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, SettingsPlace(at: PlaceAt(tab: 'finance', sub: 'payments')), size: size);
      for (final x in ['M-Pesa', 'Currency']) {
        expect(find.text(x), findsOneWidget, reason: x);
      }
      await rest(t);
      await pumpPage(t, s, SettingsPlace(at: PlaceAt(tab: 'school')), size: size);
      for (final x in ['Teaching days', 'Time zone']) {
        expect(find.text(x), findsOneWidget, reason: x);
      }
      await rest(t);
      await pumpPage(t, s, PeoplePlace(key: const Key('people'), at: PlaceAt(tab: 'staff', sub: 'teachers')), size: size);
      expect(find.text('Staff accounts'), findsNothing);
      expect(find.text('Roles and access'), findsNothing);
      // the tabs: one bar or row, each name once; Staff shows twice on a wide screen (its tab and its heading)
      for (final x in ['Students', 'Guardians', 'Departments', 'Roles']) {
        expect(find.text(x), findsOneWidget, reason: x);
      }
      expect(find.text('Staff'), findsWidgets);
      expect(find.text('No teachers yet'), findsOneWidget);
      expect(find.text('Teachers'), findsOneWidget, reason: 'the sub-tab of Staff');
      expect(t.takeException(), isNull);
      await rest(t);
    });
  }

  testWidgets('a new student: a fee is switched on, then a discount can be typed', (t) async {
    final s = await school();
    s.db.execute('UPDATE structures SET status = 1');
    final fees = optionalFees(s.db, hexOf(idOf(20)));
    final on = <String>{}, off = <String, String>{};
    await pumpPage(
      t,
      s,
      StatefulBuilder(
        builder: (c, set) => SingleChildScrollView(
          child: OptionalFeesCard(fees: fees, on: on, off: off, discounts: true, onSwitch: (id, v) => set(() => v ? on.add(id) : on.remove(id)), onDiscount: (id, v) => off[id] = v),
        ),
      ),
      size: const Size(320, 640),
      text: 1.6,
    );
    expect(find.text('Bus'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    await t.tap(find.byType(ExSwitch));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '30');
    expect((on.single, off.values.single), (fees.single.id, '30'));
    expect(t.takeException(), isNull);
  });

  for (final (label, size, text) in [('phone', const Size(320, 640), 1.6), ('wide', const Size(1280, 900), 1.0)]) {
    testWidgets('the start of a school day is set on wheels, and every later time moves with it ($label)', (t) async {
      final s = await school();
      await pumpPage(t, s, const SetupPage(), size: size, text: text);
      Future<void> tapOn(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      // a lesson of 40 minutes from the start of the day, then another of 45
      await tapOn(find.byKey(const ValueKey('bell-add-lesson')));
      await tapOn(find.byKey(const ValueKey('length-done')));
      await tapOn(find.byKey(const ValueKey('bell-add-lesson')));
      await tapOn(find.byKey(const ValueKey('length-45')));
      await tapOn(find.byKey(const ValueKey('length-done')));
      expect(t.takeException(), isNull);
      expect(find.text('08:00 to 08:40'), findsOneWidget);
      expect(find.text('08:40 to 09:25'), findsOneWidget);
      // one hour later (the first 20 pixels only start the drag): the lengths stay
      await tapOn(find.byKey(const ValueKey('bell-starts')));
      await t.ensureVisible(find.byKey(const ValueKey('Start-hour')));
      await t.pumpAndSettle();
      await t.drag(find.byKey(const ValueKey('Start-hour')), const Offset(0, -56), kind: label == 'wide' ? PointerDeviceKind.mouse : PointerDeviceKind.touch);
      await t.pumpAndSettle();
      expect(find.text('09:00 to 09:40'), findsOneWidget);
      expect(find.text('09:40 to 10:25'), findsOneWidget);
      // a tap on a number goes to it
      await t.ensureVisible(find.byKey(const ValueKey('Start-minute')));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: find.byKey(const ValueKey('Start-minute')), matching: find.text('01')).first);
      await t.pumpAndSettle();
      expect(find.text('09:01 to 09:41'), findsOneWidget);
      expect(t.takeException(), isNull);
      // saved on Save and continue: the periods hold the times
      await t.ensureVisible(find.byTooltip('Save and continue'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Save and continue'));
      await t.pumpAndSettle();
      final p = s.db.select('SELECT starts, ends FROM periods ORDER BY position');
      expect([for (final r in p) (r['starts'], r['ends'])], [(541, 581), (581, 626)]);
      await rest(t);
    });
  }

  test('a deleted class is not in what a teacher teaches', () async {
    final s = await school();
    insertRow(s.db, 'subjects', {'id': idOf(100), 'grade': idOf(10), 'name': 'Mathematics'});
    for (var i = 0; i < 2; i++) {
      insertRow(s.db, 'allocations', {'id': idOf(101 + i), 'stream': idOf(20 + i), 'subject': idOf(100), 'teacher': idOf(9), 'weekly': 5});
    }
    s.db.execute('UPDATE streams SET closed = 1 WHERE id = ?', [idOf(21)]);
    expect(teachesOf(s.db, idOf(9)), 'Mathematics 1 Blue');
    s.db.execute('UPDATE streams SET closed = 1');
    expect(teachesOf(s.db, idOf(9)), '');
    expect(rolesOf(s.db, idOf(9)), isNot(contains('Teaches')));
  });

  test('times are read from their text', () {
    expect(readTimes('480-520'), (start: 480, end: 520));
    expect(readTimes(''), isNull);
  });

  testWidgets('the sidebar shows the main sections and opens one at a time', (t) async {
    final s = await school();
    final opened = <String>[];
    var section = 'today';
    late StateSetter set;
    await pumpPage(
      t,
      s,
      StatefulBuilder(
        builder: (c, x) {
          set = x;
          return SizedBox(width: 252, child: SideNav(nodes: navOf(s.access, hasCurrentTerm: false), section: section, onOpen: opened.add, onOpenChild: opened.add));
        },
      ),
      size: const Size(1280, 900),
    );
    // People, Finance and Administration open and close with their tabs as rows inside; Notices is a plain row
    for (final x in ['People', 'Finance', 'Notices', 'Administration']) {
      expect(find.text(x), findsOneWidget, reason: x);
    }
    for (final k in ['people', 'finance', 'notices', 'admin']) {
      expect(find.byKey(ValueKey('nav-$k')), findsOneWidget, reason: k);
    }
    await t.tap(find.text('Notices'));
    expect(opened, ['notices'], reason: 'a single place opens straight away');
    opened.clear();
    await t.tap(find.text('People'));
    await t.pumpAndSettle();
    expect(opened, ['people.students'], reason: 'opens on its first tab');
    expect(find.text('Guardians'), findsOneWidget, reason: 'the tabs are rows inside');
    await t.tap(find.text('Guardians'));
    expect(opened.last, 'people.guardians');
    opened.clear();
    expect(find.text('Library'), findsNothing);
    expect(find.text('Stores'), findsNothing);
    await t.tap(find.byKey(const ValueKey('nav-Facilities')));
    await t.pumpAndSettle();
    expect(find.text('Library'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('nav-Stock')));
    await t.pumpAndSettle();
    expect(find.text('Library'), findsNothing, reason: 'the other one closes');
    await t.tap(find.text('Stores'));
    expect(opened, ['stores']);
    set(() => section = 'library');
    await t.pumpAndSettle();
    expect(find.text('Library'), findsOneWidget, reason: 'the section of the open page is open');
    expect(t.takeException(), isNull);
  });
}
