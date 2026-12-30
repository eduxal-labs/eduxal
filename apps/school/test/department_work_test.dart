// A department's own page: Members, Meetings, Records and Requests; a meeting planned, one held with minutes in two versions (the first
// published, the second a draft) and a task; the minutes as a PDF with the words of the meeting; every size, offline.
import 'dart:io';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/department_work.dart';
import 'package:eduxal_school/screens/office_departments.dart';
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter/painting.dart' show Offset, Size;
import 'package:flutter/foundation.dart' show Key;
import 'package:eduxal_school/ui/scope.dart' show go;
import 'package:material_ui/material_ui.dart' show Builder, SizedBox, Text, TextButton, TextField;
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';
import 'support/shell_kit.dart' show startShellTests;

final dept = idOf(500);

Future<dynamic> school() async {
  final s = await memorySchool();
  final now = DateTime.now().millisecondsSinceEpoch, day = 86400000;
  insertRow(s.db, 'departments', {'id': dept, 'name': 'Science', 'created': now});
  for (final (i, name) in ['Amos Head', 'Beth Member', 'Carl Member'].indexed) {
    final id = idOf(510 + i);
    insertRow(s.db, 'users', {'id': id, 'name': name, 'phone': '+25470000010$i'});
    insertRow(s.db, 'staff', {'user': id, 'title': 'Teacher', 'status': 0, 'created': now, 'updated': now});
    insertRow(s.db, 'assignments', {'staff': id, 'department': dept, 'head': i == 0 ? 1 : 0, 'created': now});
  }
  final plan = idOf(520), held = idOf(521);
  insertRow(s.db, 'dept_meetings', {
    'id': plan,
    'department': dept,
    'title': 'Review of the term',
    'starts': now + 6 * day,
    'ends': now + 6 * day + 3600000,
    'place': 'Lab',
    'agenda': 'Marks',
    'status': 0,
    'staff': idOf(510),
    'created': now,
    'updated': now,
  });
  insertRow(s.db, 'dept_meetings', {
    'id': held,
    'department': dept,
    'title': 'Term planning',
    'starts': now - 5 * day,
    'ends': now - 5 * day + 3600000,
    'place': 'Staff room',
    'agenda': 'Timetable',
    'status': 1,
    'staff': idOf(510),
    'created': now,
    'updated': now,
  });
  for (final i in [0, 1, 2]) {
    insertRow(s.db, 'dept_invites', {'meeting': held, 'user': idOf(510 + i), 'attendance': i == 2 ? 3 : 1, 'created': now, 'updated': now});
    insertRow(s.db, 'dept_invites', {'meeting': plan, 'user': idOf(510 + i), 'attendance': 0, 'created': now, 'updated': now});
  }
  insertRow(s.db, 'dept_minutes', {
    'id': idOf(530),
    'meeting': held,
    'version': 1,
    'body': 'The timetable was agreed.',
    'decisions': 'Publish on Friday',
    'status': 1,
    'author': idOf(510),
    'created': now,
    'updated': now,
    'published': now,
  });
  insertRow(s.db, 'dept_minutes', {
    'id': idOf(531),
    'meeting': held,
    'version': 2,
    'body': 'The timetable was agreed. Music is optional.',
    'status': 0,
    'author': idOf(510),
    'created': now,
    'updated': now,
  });
  insertRow(s.db, 'dept_tasks', {
    'id': idOf(540),
    'meeting': held,
    'minutes': idOf(530),
    'what': 'Publish the timetable',
    'who': idOf(511),
    'created': now,
    'updated': now,
  });
  return s;
}

/// Scrolls the page up until something that is not built yet is.
Future<void> scrollTo(WidgetTester t, Finder f) async {
  for (var i = 0; i < 20 && f.evaluate().isEmpty; i++) {
    await t.drag(find.byType(Scrollable).last, const Offset(0, -250));
    await t.pumpAndSettle();
  }
}

void main() {
  test('what a meeting list holds: when, how many were invited, who was present', () async {
    final s = await school();
    final all = meetingsOf(s.db, hexOf(dept), hexOf(idOf(511)));
    expect(all.map((m) => m.title), ['Review of the term', 'Term planning'], reason: 'the newest first');
    final held = all.firstWhere((m) => m.status == 1);
    expect(held.invited, 3);
    expect(held.present, 2, reason: 'two present, one sent an apology');
    expect(all.first.mine, 0, reason: 'invited to the one to come');
  });

  for (final (label, size, text) in [
    ('phone', const Size(390, 844), 1.0),
    ('small, large text', const Size(320, 640), 2.0),
    ('wide', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('the department page and its meeting draw ($label)', (t) async {
      await startShellTests(t);
      final s = await school();
      await pumpPage(
        t,
        s,
        DepartmentPage(id: hexOf(dept)),
        size: size,
        text: text,
      );
      for (final tab in ['Members', 'Meetings', 'Records', 'Requests']) {
        expect(find.text(tab), findsWidgets, reason: tab);
      }
      await t.tap(find.text('Meetings').first);
      await t.pumpAndSettle();
      expect(find.text('Review of the term'), findsOneWidget, reason: 'coming');
      expect(find.text('Term planning'), findsOneWidget, reason: 'before');
      await t.ensureVisible(find.text('Term planning'));
      await t.pumpAndSettle();
      await t.tap(find.text('Term planning'));
      await t.pumpAndSettle();
      await scrollTo(t, find.textContaining('The timetable was agreed'));
      expect(find.textContaining('The timetable was agreed'), findsWidgets, reason: 'the minutes are on the meeting page');
      await scrollTo(t, find.text('Publish the timetable'));
      expect(find.text('Publish the timetable'), findsWidgets, reason: 'with its task');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }

  testWidgets('the minutes print as a PDF with the department, the meeting, who came and the tasks', (t) async {
    await startShellTests(t);
    await t.runAsync(() async {
      final bytes = await minutesPdf(
        school: 'Test School',
        department: 'Science',
        title: 'Term planning',
        starts: DateTime.now().millisecondsSinceEpoch,
        place: 'Staff room',
        version: 1,
        published: DateTime.now().millisecondsSinceEpoch,
        body: 'The timetable was agreed.',
        decisions: 'Publish on Friday',
        people: [(name: 'Amos Head', state: 1), (name: 'Carl Member', state: 3)],
        tasks: [(what: 'Publish the timetable', who: 'Beth Member', due: null, done: false)],
        useFonts: false,
      );
      final dir = Directory.systemTemp.createTempSync('minutes');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}/m.pdf')..writeAsBytesSync(bytes);
      final text = Process.runSync('pdftotext', ['-layout', f.path, '-']).stdout as String;
      for (final w in [
        'Science',
        'Term planning',
        'Staff room',
        'The timetable was agreed.',
        'Publish on Friday',
        'Amos Head',
        'Carl Member',
        'Publish the timetable',
        'Beth Member',
      ]) {
        expect(text, contains(w), reason: w);
      }
    });
  });

  test('the files of minutes and records are read from the school\'s list, with or without a name', () {
    final f = deptFilesOf('[{"id":"a1","type":"application/pdf","size":3,"time":1,"name":"Plan \\"A\\".pdf"},{"id":"b2","type":"image/png","size":3,"time":1}]');
    expect([for (final x in f) x.name], ['Plan "A".pdf', 'File 2']);
    expect([for (final x in f) x.picture], [false, true]);
    expect(deptFilesOf(null), isEmpty);
    expect(deptFilesOf('not json'), isEmpty);
  });

  testWidgets('publishing asks first, leaving with unsaved minutes asks, and a draft changed by somebody else is not written over unasked', (t) async {
    await startShellTests(t);
    final s = await school();
    MinutesVersion draft() => MinutesVersion(hexOf(idOf(531)), 2, 'The timetable was agreed. Music is optional.', null, 0, hexOf(idOf(510)), null, const []);
    int queued() => s.db.count('SELECT count(*) FROM changes WHERE status = 0');
    await pumpPage(t, s, Builder(builder: (c) => TextButton(onPressed: () => go(c, MinutesPage(meeting: hexOf(idOf(521)), from: draft())), child: const Text('open'))), size: const Size(1280, 1400));
    Future<void> open() async {
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    await open();
    await t.tap(find.text('Publish to those invited'));
    await t.pumpAndSettle();
    expect(find.text('Publish the minutes?'), findsOneWidget);
    await t.tap(find.text('Cancel').last);
    await t.pumpAndSettle();
    expect(queued(), 0, reason: 'nothing is sent without a yes');
    await t.enterText(find.byType(TextField).first, 'Mine');
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await t.tap(find.text('Keep').last);
    await t.pumpAndSettle();
    // meanwhile the head changed the same draft
    s.db.execute('UPDATE dept_minutes SET body = ? WHERE id = ?', ['Theirs', idOf(531)]);
    await t.tap(find.text('Save the draft'));
    await t.pumpAndSettle();
    expect(find.text('Somebody else changed this draft'), findsOneWidget);
    await t.tap(find.text('Cancel').last);
    await t.pumpAndSettle();
    expect(s.db.value('SELECT body FROM dept_minutes WHERE id = ?', [idOf(531)]), 'Theirs');
    await t.tap(find.text('Save the draft'));
    await t.pumpAndSettle();
    await t.tap(find.text('Use mine'));
    await t.pumpAndSettle();
    expect(s.db.value('SELECT body FROM dept_minutes WHERE id = ?', [idOf(531)]), 'Mine');
    expect(find.text('open'), findsOneWidget, reason: 'saved: back without asking');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('who is invited can be changed later; those whose attendance is written down stay', (t) async {
    await startShellTests(t);
    final s = await school();
    insertRow(s.db, 'users', {'id': idOf(515), 'name': 'Dora Staff', 'phone': '+254700000199'});
    insertRow(s.db, 'staff', {'user': idOf(515), 'title': 'Bursar', 'status': 0, 'created': 1, 'updated': 1});
    await pumpPage(t, s, MeetingPage(id: hexOf(idOf(521))), size: const Size(1280, 1800));
    await t.tap(find.byTooltip('Change who is invited'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_who')));
    await t.pumpAndSettle();
    await t.tap(find.text('Dora Staff').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('multi_who')));
    await t.pumpAndSettle();
    await t.tap(find.text('Save').last);
    await t.pumpAndSettle();
    expect(s.db.count('SELECT count(*) FROM dept_invites WHERE meeting = ?', [idOf(521)]), 4);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
