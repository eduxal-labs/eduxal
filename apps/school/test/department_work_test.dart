// A department's own page (Members, Meetings, Requests: no Records), a meeting planned, one held with minutes as entries (and one written before as a text),
// the minutes taken on a page made for it, each entry kept on the device the moment it is added, the minutes read by person, as a PDF by person, and
// every page opened through the menu at every size, offline.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/department_work.dart';
import 'package:eduxal_school/screens/minutes_model.dart';
import 'package:eduxal_school/screens/minutes_page.dart';
import 'package:eduxal_school/screens/office_departments.dart';
import 'package:eduxal_school/screens/dept_people.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/foundation.dart' show Key, ValueKey;
import 'package:flutter/painting.dart' show Axis, Offset, Size;
import 'package:flutter/rendering.dart' show RenderBox;
import 'package:flutter/widgets.dart' show FakeViewPadding, Scrollable;
import 'package:material_ui/material_ui.dart' show ListView;
import 'package:flutter_test/flutter_test.dart';
import 'package:eduxal_school/screens/people_tabs.dart' show DepartmentsPlace;
import 'package:material_ui/material_ui.dart' show Scaffold, Text, TextField;

import 'support/dept_data.dart';
import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

/// Scrolls the page up until something is on the screen and can be touched.
Future<void> scrollTo(WidgetTester t, Finder f) async {
  final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical);
  for (var i = 0; i < 40 && f.hitTestable().evaluate().isEmpty; i++) {
    await t.drag(vertical.last, const Offset(0, -200), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> follow(WidgetTester t, String key) async {
  School.of(t.element(find.byType(Scaffold).first)).openSection(key);
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

/// The actions waiting to be sent, oldest first: resource, action name and the decoded message.
List<(String, String, Map<String, Object?>)> queued(SchoolCtx s) => [
  for (final r in s.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created, rowid'))
    () {
      final j = jsonDecode(r['values'] as String) as Map<String, dynamic>;
      return (j['resource'] as String, j['name'] as String, j);
    }(),
];

DeptMinutesWrite lastWrite(SchoolCtx s) {
  final r = s.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created DESC, rowid DESC');
  for (final x in r) {
    final j = jsonDecode(x['values'] as String) as Map<String, dynamic>;
    if (j['resource'] == 'dept_minutes' && j['name'] == 'write') return DeptMinutesWrite.fromBuffer(base64.decode(j['args'] as String));
  }
  throw StateError('no write waiting');
}

int waiting(SchoolCtx s, String name) => queued(s).where((q) => q.$2 == name).length;

void main() {
  shellTest('what a meeting list holds, the people of a department in their order, the entries of a version in theirs', (t) async {
    final sync = deptSync();
    final s = ctxFor(sync);
    final all = meetingsOf(s.db, hexOf(D.dept), myHex);
    expect(all.map((m) => m.title), ['Equipment check', 'Review of the term', 'Budget meeting', 'Term planning'].where((x) => x != 'Budget meeting').toList() + ['Budget meeting'], reason: 'the newest first');
    final held = all.firstWhere((m) => m.title == 'Term planning');
    expect(held.invited, 6);
    expect(held.present, 5, reason: 'five present, one sent an apology');
    expect(all.firstWhere((m) => m.title == 'Review of the term').mine, 0, reason: 'invited to the one to come');
    expect(deptMembers(s.db, hexOf(D.dept)).map((m) => (m.name, m.rank.label)).take(3), [('Hana Head', 'Head'), ('Dan Deputy', 'Deputy'), ('Mia Member', 'Member')], reason: 'the head, then the deputies, then the members');
    final v1 = entriesOf(s.db, hexOf(D.v1));
    expect(v1.map((e) => e.kind), [0, 0, 1, 2, 0]);
    expect(v1.first.person, isNull, reason: 'the first is about the whole meeting');
    expect(plainOf(v1, (u) => 'X'), startsWith('The meeting began'));
    expect(plainOf(v1, (u) => 'X'), contains('X: Decision: Publish the timetable on Friday'));
    expect(hasRecords(s.db, hexOf(D.dept)), isTrue);
  });

  for (final (label, size, text) in [('phone', const Size(390, 844), 1.0), ('small, large text', const Size(320, 640), 2.0), ('wide 1024', const Size(1024, 768), 1.0), ('wide', const Size(1280, 800), 1.0)]) {
    shellTest('through the menu: People, Departments, the department, its meetings and a meeting with its minutes ($label)', (t) async {
      final sync = deptSync();
      await pumpShell(t, sync.id, size: size, text: text);
      await follow(t, 'departments');
      expect(find.byType(DepartmentsPlace), findsOneWidget);
      await t.tap(find.text('Sciences').first);
      await t.pumpAndSettle();
      for (final tab in ['Members', 'Meetings', 'Requests']) {
        expect(find.text(tab), findsWidgets, reason: tab);
      }
      expect(find.text('Records'), findsNothing, reason: 'no Records tab: what is written belongs to a meeting');
      expect(find.text('Head'), findsOneWidget);
      expect(find.text('Deputy'), findsOneWidget);
      final names = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''];
      expect(names.indexOf('Hana Head'), lessThan(names.indexOf('Dan Deputy')), reason: 'Head, then Deputy, first in the list');
      expect(names.indexOf('Dan Deputy'), lessThan(names.indexOf('Mia Member')));
      // records written before: a quiet line opens them to read
      await scrollTo(t, find.textContaining('written before'));
      await t.tap(find.textContaining('written before'));
      await t.pumpAndSettle();
      expect(find.text('Lab rules'), findsOneWidget);
      expect(find.byTooltip('Add a record'), findsNothing, reason: 'read only');
      await t.tap(find.text('Lab rules'));
      await t.pumpAndSettle();
      expect(find.text('Goggles on.'), findsOneWidget);
      // leave through the menu again (on a wide screen the system Back button goes to Home from a page inside the menu)
      await follow(t, 'departments');
      await t.tap(find.text('Sciences').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Meetings').first);
      await t.pumpAndSettle();
      expect(find.text('Review of the term'), findsOneWidget, reason: 'coming');
      expect(find.text('Term planning'), findsOneWidget, reason: 'before');
      expect(find.byTooltip('Plan a meeting'), findsWidgets, reason: 'the add button of the tabs row');
      await scrollTo(t, find.text('Term planning'));
      await t.tap(find.text('Term planning'));
      await t.pumpAndSettle();
      expect(find.text('Hana Head'), findsWidgets, reason: 'who spoke');
      await scrollTo(t, find.text('Put the timetable on the notice board'));
      expect(find.text('Put the timetable on the notice board'), findsWidgets, reason: 'a task entry, and its task');
      await scrollTo(t, find.text('Decisions'.toUpperCase()));
      expect(find.text('Publish the timetable on Friday'), findsWidgets, reason: 'a decision, in its own short list');
      expect(find.text('History'.toUpperCase()), findsNothing, reason: 'one published version has no history to show');
      expect(t.takeException(), isNull);
    });
  }

  shellTest('the system Back button goes back one page at a time on a phone', (t) async {
    final sync = deptSync();
    await pumpShell(t, sync.id);
    await follow(t, 'departments');
    await t.tap(find.text('Sciences').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Meetings').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Term planning'));
    await t.pumpAndSettle();
    expect(find.byType(MeetingPage), findsOneWidget);
    await systemBack(t);
    expect(find.byType(MeetingPage), findsNothing);
    expect(find.byType(DepartmentPage), findsOneWidget);
    await systemBack(t);
    expect(find.byType(DepartmentPage), findsNothing);
    expect(find.byType(DepartmentsPlace), findsOneWidget);
  });

  shellTest('the minutes written before as one text show in full, with their decisions and tasks; a new version starts from them', (t) async {
    final sync = deptSync();
    final s = ctxFor(sync);
    await pumpThemed(t, s, MeetingPage(id: hexOf(D.oldText)));
    expect(find.textContaining('order chemicals'), findsWidgets);
    expect(find.text('Chemicals first'), findsOneWidget);
    expect(find.text('Order chemicals'), findsOneWidget, reason: 'the decisions');
    await scrollTo(t, find.text('Get three quotes'));
    expect(find.text('Get three quotes'), findsOneWidget);
    await t.tap(find.text('Change as a new version'));
    await t.pumpAndSettle();
    final draft = s.db.first('SELECT id, version FROM dept_minutes WHERE meeting = ? AND status = 0', [D.oldText]);
    expect(draft, isNotNull, reason: 'the draft is made on this device at once');
    expect(draft!['version'], 2);
    final copied = entriesOf(s.db, hexOf(draft['id']));
    expect(copied.map((e) => e.kind), [0, 1, 2], reason: 'the text, its decision and its task');
    expect(copied.first.said, contains('order chemicals'));
    expect(copied.last.who, hexOf(D.member));
    expect(find.byType(MinutesPage), findsOneWidget, reason: 'the minutes page opened on it');
    expect(waiting(s, 'write'), 1);
    expect(lastWrite(s).entries.length, 3);
  });

  group('taking the minutes', () {
    Future<(SchoolCtx, void Function())> start(WidgetTester t, {Size size = const Size(390, 844), String? draft, bool fresh = true}) async {
      final sync = deptSync();
      final s = ctxFor(sync);
      await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.coming), draft: draft), size: size);
      return (s, () {});
    }

    Future<void> choose(WidgetTester t, List<int> person) async {
      await t.tap(find.byKey(ValueKey(person.isEmpty ? 'who-whole' : 'who-${hexOf(person)}')));
      await t.pump();
    }

    Future<void> write(WidgetTester t, String words) async {
      await t.enterText(find.byType(TextField).last, words);
      await t.pump();
    }

    shellTest('each entry is kept on the device when it is added, and waits to be sent; nobody is chosen again by accident', (t) async {
      final (s, _) = await start(t);
      expect(find.text('Nothing written yet'), findsOneWidget);
      await write(t, 'No one is chosen.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      expect(find.text('Choose who spoke first.'), findsOneWidget, reason: 'it says why');
      expect(s.db.count('SELECT count(*) FROM dept_entries'), 6, reason: 'those of the held meeting only: nothing was written');
      await choose(t, D.head);
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      expect(s.db.count('SELECT count(*) FROM dept_entries WHERE meeting = ?', [D.coming]), 1);
      final e = s.db.first('SELECT * FROM dept_entries WHERE meeting = ?', [D.coming])!;
      expect(hexOf(e['person']), hexOf(D.head));
      expect(e['said'], 'No one is chosen.');
      expect(e['kind'], 0);
      final m = s.db.first('SELECT * FROM dept_minutes WHERE meeting = ?', [D.coming])!;
      expect(m['status'], 0, reason: 'the draft is made with the first entry');
      expect(m['version'], 1);
      expect(find.text('Choose who spoke'), findsOneWidget, reason: 'nobody is chosen for the next entry');
      expect(t.widget<TextField>(find.byType(TextField).last).controller!.text, isEmpty);
      // the school hears of it as a save of that entry
      final w = lastWrite(s);
      expect(w.entries.single.said, 'No one is chosen.');
      expect(hexOf(w.entries.single.person), hexOf(D.head));
      expect(hexOf(w.id), hexOf(m['id']));
      // a second one, about the whole meeting
      await choose(t, const []);
      await write(t, 'The room was warm.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      final rows = entriesOf(s.db, hexOf(m['id']));
      expect(rows.map((x) => x.said), ['No one is chosen.', 'The room was warm.']);
      expect(rows.last.person, isNull);
      expect(rows.map((x) => x.pos), [0, 1]);
      expect(waiting(s, 'write'), 2, reason: 'sent in the order they were written, when there is a connection');
      expect(t.takeException(), isNull);
    });

    shellTest('someone who speaks is marked present, once', (t) async {
      final (s, _) = await start(t);
      int att() => s.db.value('SELECT attendance FROM dept_invites WHERE meeting = ? AND user = ?', [D.coming, D.deputy]) as int;
      expect(att(), 0);
      await choose(t, D.deputy);
      await write(t, 'One thing.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      expect(att(), 1);
      expect(waiting(s, 'mark'), 1);
      await choose(t, D.deputy);
      await write(t, 'Another.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      expect(waiting(s, 'mark'), 1, reason: 'not written down again');
      // an apology is not overwritten by speaking... the one who sent it is there now, so it is: only "invited" turns present
      s.db.execute('UPDATE dept_invites SET attendance = 3 WHERE meeting = ? AND user = ?', [D.coming, D.member]);
      s.db.touch({'dept_invites'});
      await t.pump();
      await choose(t, D.member);
      await write(t, 'I came after all.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      expect(s.db.value('SELECT attendance FROM dept_invites WHERE meeting = ? AND user = ?', [D.coming, D.member]), 3, reason: 'what was written down is not changed by itself');
    });

    shellTest('a decision, and a task that has a person (the speaker by default) and is a task of its own', (t) async {
      final (s, _) = await start(t);
      await choose(t, D.head);
      await t.tap(find.text('Decision'));
      await t.pump();
      await write(t, 'Order goggles.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      expect(s.db.first('SELECT kind FROM dept_entries WHERE said = ?', ['Order goggles.'])!['kind'], 1);
      expect(find.text('Choose who spoke'), findsOneWidget);
      await choose(t, D.deputy);
      await t.tap(find.text('Task').first);
      await t.pump();
      expect(find.text('Dan Deputy'), findsWidgets, reason: 'the task is his unless said otherwise');
      await write(t, 'Count the goggles.');
      await t.tap(find.byTooltip('Add'));
      await t.pump();
      final e = s.db.first('SELECT id, kind, who FROM dept_entries WHERE said = ?', ['Count the goggles.'])!;
      expect(e['kind'], 2);
      expect(hexOf(e['who']), hexOf(D.deputy));
      expect(s.db.first('SELECT what, who FROM dept_tasks WHERE id = ?', [e['id']])!['what'], 'Count the goggles.');
      // about the whole meeting, a task needs a person to do it
      await choose(t, const []);
      await t.tap(find.text('Task').first);
      await t.pump();
      await write(t, 'Somebody should.');
      await t.tap(find.byTooltip('Add'));
      await t.pumpAndSettle();
      expect(s.db.count('SELECT count(*) FROM dept_entries WHERE said = ?', ['Somebody should.']), 0, reason: 'not written without a person');
    });

    shellTest('tap an entry: move it up or down, delete it and take the deletion back', (t) async {
      final sync = deptSync();
      final s = ctxFor(sync);
      await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)), size: const Size(1280, 800));
      // a draft with three entries
      s.db.execute("INSERT INTO dept_entries (id, minutes, meeting, pos, person, said, kind, at, created, updated) VALUES (?, ?, ?, 1, NULL, 'Second', 0, 2, 1, 1)", [D.e(11), D.v2, D.held]);
      s.db.execute("INSERT INTO dept_entries (id, minutes, meeting, pos, person, said, kind, at, created, updated) VALUES (?, ?, ?, 2, NULL, 'Third', 0, 3, 1, 1)", [D.e(12), D.v2, D.held]);
      s.db.touch({'dept_entries'});
      await t.pump();
      List<String> order() => entriesOf(s.db, hexOf(D.v2)).map((e) => e.said).toList();
      expect(order(), ['A draft entry of the next version.', 'Second', 'Third']);
      await t.tap(find.text('Third'));
      await t.pumpAndSettle();
      expect(find.text('Move down'), findsNothing, reason: 'the last cannot go down');
      await t.tap(find.text('Move up'));
      await t.pumpAndSettle();
      expect(order(), ['A draft entry of the next version.', 'Third', 'Second']);
      await t.tap(find.text('A draft entry of the next version.'));
      await t.pumpAndSettle();
      expect(find.text('Move up'), findsNothing, reason: 'the first cannot go up');
      await t.tap(find.text('Move down'));
      await t.pumpAndSettle();
      expect(order(), ['Third', 'A draft entry of the next version.', 'Second']);
      await t.tap(find.text('Second'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(order(), ['Third', 'A draft entry of the next version.']);
      expect(lastWrite(s).removed.length, 1);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(order(), ['Third', 'A draft entry of the next version.', 'Second'], reason: 'taken back, in its place');
      expect(lastWrite(s).entries.single.said, 'Second');
      await t.pump(const Duration(seconds: 12));
    });

    shellTest('publishing asks first, and an unwritten line is never lost without asking', (t) async {
      final sync = deptSync();
      final s = ctxFor(sync);
      await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)), size: const Size(1280, 800));
      await t.tap(find.text('Publish'));
      await t.pumpAndSettle();
      expect(find.text('Publish the minutes?'), findsOneWidget);
      await t.tap(find.text('Cancel').last);
      await t.pumpAndSettle();
      expect(waiting(s, 'publish'), 0, reason: 'nothing is sent without a yes');
      await write(t, 'Not added yet');
      await t.tap(find.text('Publish'));
      await t.pumpAndSettle();
      expect(find.text('Publish the minutes?'), findsNothing);
      expect(find.textContaining('not added yet'), findsOneWidget, reason: 'it says so');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Leave with words not added?'), findsOneWidget, reason: 'the system Back button asks');
      await t.tap(find.text('Stay'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, '');
      await t.pump();
      await t.tap(find.text('Publish'));
      await t.pumpAndSettle();
      await t.tap(find.text('Publish').last);
      await t.pumpAndSettle();
      expect(waiting(s, 'publish'), 1);
      expect(s.db.value('SELECT status FROM dept_minutes WHERE id = ?', [D.v2]), 1);
      await t.pump(const Duration(seconds: 10));
    });

    shellTest('someone who may not invite, or mark attendance, is not shown how', (t) async {
      final sync = deptSync(who: whos.firstWhere((w) => w.name == 'plain staff'));
      // the one who writes the minutes: may save and mark where they are the author, nothing more
      final s = ctxFor(sync, owner: false, grants: [grantOf('dept_minutes', 'write'), grantOf('dept_meetings', 'view'), grantOf('dept_meetings', 'list')]);
      await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.coming)));
      expect(find.byTooltip('Invite someone'), findsNothing);
      expect(find.byTooltip('Who came'), findsNothing);
    });
  });

  for (final (label, size, text) in [('phone', const Size(390, 844), 1.0), ('small, large text', const Size(320, 640), 2.0), ('wide 1024', const Size(1024, 768), 1.0), ('wide', const Size(1280, 800), 1.0)]) {
    shellTest('the minutes page with many entries and a task being written, every control at least 44 px ($label)', (t) async {
      final sync = deptSync();
      final s = ctxFor(sync);
      for (var i = 0; i < 80; i++) {
        s.db.execute(
          'INSERT INTO dept_entries (id, minutes, meeting, pos, person, said, kind, who, due, at, created, updated) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 1)',
          [idOf(300 + i), D.v2, D.held, 10 + i, i % 7 == 0 ? null : [D.head, D.deputy, D.member, D.scribe, D.guest][i % 5], 'Entry number ${i + 1}: the lab will be shared by two classes, and the keys kept by the technician.', i % 9 == 4 ? 1 : (i % 9 == 7 ? 2 : 0), i % 9 == 7 ? D.member : null, null, i * 1000],
        );
      }
      s.db.touch({'dept_entries'});
      await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)), size: size, text: text);
      await t.tap(find.byKey(ValueKey('who-${hexOf(D.deputy)}')));
      await t.pump();
      await t.tap(find.text('Task').first);
      await t.pump();
      expect(find.text('Dan Deputy'), findsWidgets);
      await t.enterText(find.byType(TextField).last, 'A long task: ' + 'count and check everything in the storeroom ' * 3);
      await t.pump();
      for (final tip in ['Add', 'Invite someone', 'Who came', 'More']) {
        for (final e in find.byTooltip(tip).evaluate()) {
          final box = e.renderObject! as RenderBox;
          expect(box.size.width, greaterThanOrEqualTo(44), reason: tip);
          expect(box.size.height, greaterThanOrEqualTo(44), reason: tip);
        }
      }
      for (final e in find.byKey(ValueKey('who-${hexOf(D.head)}')).evaluate()) {
        expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(44), reason: 'a person to choose');
      }
      await t.drag(find.byType(ListView).last, const Offset(0, -3000), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
    });
  }

  shellTest('on a phone the writing place stays above the keyboard', (t) async {
    final sync = deptSync();
    final s = ctxFor(sync);
    await pumpThemed(t, s, MinutesPage(meeting: hexOf(D.held), draft: hexOf(D.v2)));
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    addTearDown(t.view.resetViewInsets);
    await t.pump(const Duration(milliseconds: 600));
    final field = t.getRect(find.byType(TextField).last);
    expect(field.bottom, lessThanOrEqualTo(844 - 336), reason: 'the words are above the keyboard');
    expect(t.getRect(find.byTooltip('Add')).bottom, lessThanOrEqualTo(844 - 336), reason: 'and so is Add');
    expect(t.takeException(), isNull);
  });

  shellTest('the minutes on the meeting page can be filtered by person, and a task is ticked off by the one who has it', (t) async {
    final sync = deptSync();
    final s = ctxFor(sync);
    await pumpThemed(t, s, MeetingPage(id: hexOf(D.held)), size: const Size(1280, 1400));
    expect(find.text('The labs need new goggles before March.'), findsOneWidget);
    await t.tap(find.text('Show'));
    await t.pumpAndSettle();
    await t.tap(find.text('Dan Deputy').last);
    await t.pumpAndSettle();
    expect(find.text('The labs need new goggles before March.'), findsOneWidget);
    expect(find.text('The meeting began with the minutes of the last one.'), findsNothing, reason: 'only what Dan said');
    expect(find.text('The timetable was agreed. Music is an optional subject in every grade, and practical studies are taken jointly by all classes.'), findsNothing);
    await scrollTo(t, find.byTooltip('Tick off Put the timetable on the notice board'));
    await t.tap(find.byTooltip('Tick off Put the timetable on the notice board'));
    await t.pump();
    expect(s.db.value('SELECT done FROM dept_tasks WHERE id = ?', [D.task]), isNotNull);
    expect(waiting(s, 'done'), 1);
  });

  shellTest('the minutes print as a PDF by person, with decisions and tasks marked', (t) async {
    await t.runAsync(() async {
      final bytes = await minutesPdf(
        school: 'Test School',
        department: 'Science',
        title: 'Term planning',
        starts: DateTime.now().millisecondsSinceEpoch,
        place: 'Staff room',
        version: 1,
        published: DateTime.now().millisecondsSinceEpoch,
        body: 'text',
        entries: [
          (person: '', kind: 0, said: 'It began.', who: null, due: null, done: false, at: 1),
          (person: 'Hana Head', kind: 0, said: 'The timetable was agreed.', who: null, due: null, done: false, at: 2),
          (person: 'Dan Deputy', kind: 1, said: 'Publish on Friday', who: null, due: null, done: false, at: 3),
          (person: 'Hana Head', kind: 2, said: 'Put it on the board', who: 'Mia Member', due: DateTime(2027, 1, 3).millisecondsSinceEpoch, done: false, at: 4),
        ],
        people: [(name: 'Hana Head', state: 1), (name: 'Mia Member', state: 3)],
        tasks: [(what: 'Put it on the board', who: 'Mia Member', due: null, done: false)],
        useFonts: false,
      );
      final dir = Directory.systemTemp.createTempSync('minutes');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}/m.pdf')..writeAsBytesSync(bytes);
      final text = Process.runSync('pdftotext', ['-layout', f.path, '-']).stdout as String;
      for (final w in ['Science', 'Term planning', 'Staff room', 'The whole meeting', 'Hana Head', 'The timetable was agreed.', 'DECISION', 'Publish on Friday', 'TASK', 'Put it on the board', 'Mia Member', 'Attendance', 'Decisions']) {
        expect(text, contains(w), reason: w);
      }
      expect(text.indexOf('It began.'), lessThan(text.indexOf('The timetable was agreed.')), reason: 'the whole meeting first');
      // written before: the text as it was
      final old = await minutesPdf(school: 'S', department: 'D', title: 'Old', starts: 0, version: 1, published: 1, body: 'We agreed to order chemicals.', decisions: 'Order chemicals', people: const [], tasks: const [], useFonts: false);
      final g = File('${dir.path}/o.pdf')..writeAsBytesSync(old);
      final t2 = Process.runSync('pdftotext', ['-layout', g.path, '-']).stdout as String;
      expect(t2, contains('We agreed to order chemicals.'));
      expect(t2, contains('Order chemicals'));
    });
  });

  test('the files of minutes and records are read from the school\'s list, with or without a name', () {
    final f = deptFilesOf('[{"id":"a1","type":"application/pdf","size":3,"time":1,"name":"Plan \\"A\\".pdf"},{"id":"b2","type":"image/png","size":3,"time":1}]');
    expect([for (final x in f) x.name], ['Plan "A".pdf', 'File 2']);
    expect([for (final x in f) x.picture], [false, true]);
    expect(deptFilesOf(null), isEmpty);
    expect(deptFilesOf('not json'), isEmpty);
  });

  shellTest('who is invited can be changed later; those whose attendance is written down stay', (t) async {
    final sync = deptSync();
    final s = ctxFor(sync);
    insertRow(s.db, 'users', {'id': idOf(260), 'name': 'Aaron Extra', 'phone': '+254700000260'});
    insertRow(s.db, 'staff', {'user': idOf(260), 'title': 'Teacher', 'status': 0, 'created': 1, 'updated': 1});
    await pumpThemed(t, s, MeetingPage(id: hexOf(D.coming)), size: const Size(1280, 1800));
    await t.tap(find.byTooltip('Change who is invited'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_who')));
    await t.pumpAndSettle();
    await t.tap(find.text('Aaron Extra').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_who')));
    await t.pumpAndSettle();
    await t.tap(find.text('Save').last);
    await t.pumpAndSettle();
    expect(waiting(s, 'invite'), 1, reason: 'sent');
    expect(s.db.count('SELECT count(*) FROM dept_invites WHERE meeting = ?', [D.coming]), 7);
    expect(waiting(s, 'invite'), 1);
  });
}
