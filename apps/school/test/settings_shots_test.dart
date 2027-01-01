// With SHOTS=/some/folder writes a picture of each new page (Settings and its parts, the Invites tab, Home with a reminder, the folded sidebar) with the
// app's own fonts, at a phone and a wide size, for looking at. Nothing is written without SHOTS, and the pictures are never kept in the repository.
import 'dart:io';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const _owner = Who('owner', owner: true, me: {'staff'}, dests: []);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 350));
  }
}

void main() {
  if (Platform.environment['SHOTS'] == null) {
    test('no SHOTS folder: nothing to write', () {});
    return;
  }
  for (final (name, size) in [('phone', const Size(390, 844)), ('wide', const Size(1280, 800))]) {
    shellTest('pictures at $name', (t) async {
      session.user.put('sidebar', null);
      final s = schoolOf(_owner, full: true);
      final db = s.db;
      final now = DateTime.now().millisecondsSinceEpoch;
      insertRow(db, 'grades', {'id': idOf(210), 'name': 'Grade 8', 'position': 8});
      insertRow(db, 'subjects', {'id': idOf(211), 'grade': idOf(10), 'name': 'English', 'position': 1});
      insertRow(db, 'subjects', {'id': idOf(212), 'grade': idOf(10), 'name': 'Swimming', 'position': 2, 'own': 1, 'exams': 0});
      insertRow(db, 'subjects', {'id': idOf(213), 'grade': idOf(210), 'name': 'Mathematics', 'position': 0});
      for (var i = 0; i < 3; i++) {
        insertRow(db, 'users', {'id': idOf(300 + i), 'name': ['Mercy Achieng', 'Brian Kiptoo', 'Faith Wanjiru'][i], 'phone': '+25473000000$i'});
        insertRow(db, 'memberships', {'user': idOf(300 + i), 'status': 0, 'created': now - (4 + i * 3) * 86400000});
        insertRow(db, 'staff', {'user': idOf(300 + i), 'title': ['Teacher', 'Bursar', 'Cook'][i], 'status': 0, 'created': now, 'updated': now});
      }
      db.touch({'grades', 'subjects', 'users', 'memberships', 'staff'});
      final tall = Size(size.width, size.height < 900 ? 1500 : size.height);
      await pumpShell(t, s.id, size: size == const Size(390, 844) ? const Size(390, 844) : size);
      await _settle(t);
      await snap(t, 'home-$name');
      if (name == 'phone') {
        await t.tap(find.byKey(const Key('needsPill')));
        await _settle(t);
        await snap(t, 'needs-sheet-phone');
        await t.tapAt(const Offset(195, 60));
        await _settle(t);
      }
      for (final part in ['school', 'academics', 'finance', 'idcards', 'records']) {
        School.of(t.element(find.byType(Scaffold).first)).openSection('settings.$part');
        await _settle(t);
        await snap(t, 'settings-$part-$name');
      }
      School.of(t.element(find.byType(Scaffold).first)).openSection('settings.finance.payments');
      await _settle(t);
      await snap(t, 'settings-finance-payments-$name');
      School.of(t.element(find.byType(Scaffold).first)).openSection('academics.subjects');
      await _settle(t);
      await snap(t, 'subjects-grades-$name');
      await t.tap(find.byKey(Key('grade-${hexOf(idOf(10))}')));
      await _settle(t);
      await snap(t, 'subjects-grade-$name');
      await t.pumpWidget(const SizedBox());
      await pumpShell(t, s.id, size: size);
      School.of(t.element(find.byType(Scaffold).first)).openSection('people.staff.invites');
      await _settle(t);
      await snap(t, 'invites-$name');
      await t.tap(find.byKey(const Key('invites-snooze')));
      await _settle(t);
      await snap(t, 'invites-asleep-$name');
      if (name == 'wide') {
        session.user.put('sidebar', 'folded');
        await t.pumpWidget(const SizedBox());
        await pumpShell(t, s.id, size: size);
        await _settle(t);
        await snap(t, 'folded-home');
        await t.tap(find.byKey(const ValueKey('rail-people')));
        await _settle(t);
        await snap(t, 'folded-menu');
        await t.tapAt(const Offset(900, 700));
        await _settle(t);
        session.user.put('sidebar', null);
      }
      expect(tall.width, size.width);
    });
  }
}
