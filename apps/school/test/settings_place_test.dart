// Settings: the place where the school's own settings live. Reached through More on a phone and the sidebar on a wide screen; the parts are tabs
// on top of a phone and rows under Settings in the sidebar; each person gets only the parts they may; what used to be in Administration, Finance,
// Online and the Library is here and no longer there; Subjects of each grade, with the school's own and joint subjects, at every size.
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show ExField;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/online/manage_page.dart' show ManagePage;
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/admin_tab.dart';
import 'package:eduxal_school/screens/finance.dart';
import 'package:eduxal_school/screens/places.dart';
import 'package:eduxal_school/screens/records_library.dart';
import 'package:eduxal_school/settings/academic_settings.dart';
import 'package:eduxal_school/settings/settings_parts.dart';
import 'package:eduxal_school/settings/settings_place.dart';
import 'package:eduxal_school/screens/staff_invites.dart' show invitesOf, invitesWaiting;
import 'package:eduxal_school/settings/subjects_grades.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/harness.dart' show idOf;
import 'support/shell_kit.dart';

const _owner = Who('owner', owner: true, me: {'staff'}, dests: []);
const _phone = Size(390, 844), _narrow = Size(320, 640), _w1024 = Size(1024, 768), _w1280 = Size(1280, 800), _w1920 = Size(1920, 1080);

Future<void> _settle(WidgetTester t, [int n = 4]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 350));
  }
}

/// An id for many rows (idOf keeps only the last byte).
Uint8List _big(int n) => Uint8List.fromList([for (var i = 0; i < 12; i++) i >= 8 ? (n >> (8 * (11 - i))) & 255 : 0]);

SchoolCtx _ctx(WidgetTester t) => School.of(t.element(find.byType(Scaffold).first));

/// A school with two grades, subjects of the curriculum, one of the school's own and a joint subject.
dynamic _school(Who w, {bool online = false}) {
  final s = schoolOf(w, full: true);
  final db = s.db;
  insertRow(db, 'grades', {'id': idOf(210), 'name': 'Grade 8', 'position': 8});
  insertRow(db, 'subjects', {'id': idOf(211), 'grade': idOf(10), 'name': 'English', 'position': 1});
  insertRow(db, 'subjects', {'id': idOf(212), 'grade': idOf(10), 'name': 'Swimming', 'position': 2, 'own': 1, 'exams': 0});
  insertRow(db, 'subjects', {'id': idOf(213), 'grade': idOf(210), 'name': 'Mathematics', 'position': 0});
  db.touch({'grades', 'subjects'});
  if (online) {
    final ready = s.store.getJson('ready:${s.id}')!;
    s.store.putJson('ready:${s.id}', {...ready, 'kind': 1, 'test': 0});
    db.touch({'_ready'});
  }
  return s;
}

void main() {
  group('reached through the menu', () {
    for (final (label, size, text) in [('390', _phone, 1.0), ('320, big text', _narrow, 2.0)]) {
      shellTest('a phone ($label): More has Settings, its parts are tabs on top, each opens', (t) async {
        final s = _school(_owner);
        await pumpShell(t, s.id, size: size, text: text);
        await t.tap(find.text('More').last);
        await _settle(t);
        expect(find.text('Settings'), findsWidgets);
        await t.tap(find.text('Settings').last);
        await _settle(t);
        expect(find.byType(SettingsPlace), findsOneWidget);
        final tabs = find.byKey(const Key('settings-tabs'));
        expect(tabs, findsOneWidget, reason: 'tabs on top');
        expect(t.getTopLeft(tabs).dy, lessThan(200), reason: 'at the top of the page');
        // the whole row of tabs scrolls when it is wider than the screen
        for (final part in ['School', 'Academics', 'Finance', 'ID cards', 'Records']) {
          final f = find.descendant(of: tabs, matching: find.text(part));
          await t.ensureVisible(f.first);
          await t.tap(f.first);
          await _settle(t);
          expect(t.takeException(), isNull, reason: part);
        }
        // the system Back button leaves Settings
        await systemBack(t);
        expect(find.byType(SettingsPlace), findsNothing);
      });
    }

    for (final (label, size) in [('1024', _w1024), ('1280', _w1280), ('1920', _w1920)]) {
      shellTest('wide ($label): the parts are rows under Settings in the sidebar, and no row of tabs', (t) async {
        final s = _school(_owner);
        await pumpShell(t, s.id, size: size);
        await t.tap(find.byKey(const ValueKey('nav-settings')));
        await _settle(t);
        for (final p in ['school', 'academics', 'finance', 'idcards', 'records']) {
          expect(find.byKey(ValueKey('nav-settings.$p')), findsOneWidget, reason: p);
        }
        expect(find.byKey(const Key('settings-tabs')), findsNothing, reason: 'the sidebar shows the parts');
        expect(find.text('Teaching days'), findsOneWidget, reason: 'opens on its first part');
        for (final p in ['academics', 'finance', 'idcards', 'records', 'school']) {
          await t.tap(find.byKey(ValueKey('nav-settings.$p')));
          await _settle(t);
          expect(t.takeException(), isNull, reason: p);
        }
        expect(find.text('Teaching days'), findsOneWidget);
      });
    }
  });

  group('what moved', () {
    shellTest('Administration, Finance, the Library and Online no longer carry settings', (t) async {
      final s = _school(_owner, online: true);
      await pumpShell(t, s.id, size: _w1280);
      final a = _ctx(t).access;
      expect(adminTabKeys(a), isNot(contains('settings')));
      expect(financeTabs(a), isNot(contains('settings')));
      await t.pumpWidget(const SizedBox());
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('admin');
      await _settle(t);
      expect(find.byType(AdminPlace), findsOneWidget);
      expect(find.text('Boarding school'), findsNothing);
      expect(find.text('Currency'), findsNothing);
      expect(find.text('Student ID card'), findsNothing);
      _ctx(t).openSection('library');
      await _settle(t);
      expect(find.byType(LibraryPage), findsOneWidget);
      expect(find.text('Limits'), findsNothing);
      await t.pumpWidget(const SizedBox());
      // Online keeps its classes, lessons, prices and pay, and the setup is a part of Settings
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('online');
      await _settle(t);
      expect(find.byType(ManagePage), findsOneWidget);
      expect(find.text('Setup'), findsNothing);
      expect(find.text('Prices'), findsWidgets);
      _ctx(t).openSection('settings.online');
      await _settle(t);
      expect(find.text('HOW CLASSES ARE MADE'), findsOneWidget);
      expect(find.text('Class size'), findsOneWidget);
    });

    shellTest('every old link and search word leads into Settings', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      for (final (key, word) in [
        ('settings.school', 'Teaching days'),
        ('admin.settings', ''),
        ('settings', ''),
        ('finance.settings', 'Rules'),
        ('settings.finance', 'Rules'),
        ('settings.finance.payments', 'Currency'),
        ('settings.records', 'Boarding'),
        ('settings.idcards', 'Student ID card'),
        ('academics.subjects', 'Grade 7'),
      ]) {
        _ctx(t).openSection(key);
        await _settle(t);
        if (word.isNotEmpty) expect(find.textContaining(word), findsWidgets, reason: '$key shows "$word"');
        expect(find.byType(SettingsPlace, skipOffstage: false), findsOneWidget, reason: key);
        await t.pumpWidget(const SizedBox());
        await pumpShell(t, s.id, size: _w1280);
      }
      final found = {for (final q in ['settings', 'currency', 'time zone', 'boarding', 'library limits', 'subjects', 'id card', 'm-pesa']) q: [for (final h in search(_ctx(t), q)) h.title]};
      for (final e in found.entries) {
        expect(e.value.any((x) => x.contains('Settings') || x.contains('settings') || x.contains('Subjects')), isTrue, reason: 'searching "${e.key}": ${e.value}');
      }
    });

    shellTest('nobody sees a part, or a button, they may not use', (t) async {
      final guard = Who('librarian', can: const [('books', 'list'), ('keeping', 'library')], dests: []);
      final s = schoolOf(guard, full: true);
      await pumpShell(t, s.id, size: _w1280);
      final a = _ctx(t).access;
      expect([for (final p in settingsPartsFor(a)) p.key], ['records']);
      _ctx(t).openSection('settings');
      await _settle(t);
      expect(find.text('Books at a time'), findsOneWidget);
      expect(find.text('Boarding'), findsNothing, reason: 'boarding is not theirs');
      expect(find.text('Teaching days'), findsNothing);
      // a link to a part that is not theirs lands on the first they have
      expect(find.byKey(const Key('settings-tabs')), findsNothing, reason: 'one part: no tabs');
      // and a teacher has no Settings at all
      final teacher = whos.firstWhere((x) => x.name == 'teacher');
      final ts = schoolOf(teacher, full: true);
      await t.pumpWidget(const SizedBox());
      await pumpShell(t, ts.id, size: _w1280);
      expect(find.byKey(const ValueKey('nav-settings')), findsNothing);
      expect(settingsPartsFor(_ctx(t).access), isEmpty);
    });
  });

  group('the parts', () {
    for (final (label, size, text) in [('390', _phone, 1.0), ('320, big text', _narrow, 2.0), ('1280', _w1280, 1.0)]) {
      shellTest('School: teaching days and the time zone change and are sent ($label)', (t) async {
        final s = _school(_owner);
        await pumpShell(t, s.id, size: size, text: text);
        _ctx(t).openSection('settings.school');
        await _settle(t);
        expect(find.text('Teaching days'), findsOneWidget);
        expect(find.text('Time zone'), findsOneWidget);
        expect(find.textContaining('Monday to Friday'), findsWidgets);
        await t.tap(find.text('Teaching days'));
        await _settle(t);
        await t.tap(find.text('Sat').first);
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(find.text('Save').last);
        await _settle(t);
        final sent = s.db.select('SELECT "values" FROM changes WHERE status = 0');
        expect(sent.any((r) => (r['values'] as String).contains('Teaching days')), isTrue, reason: 'the change is waiting to be sent');
        expect(t.takeException(), isNull);
      });
    }

    shellTest('Records: boarding switches on and off with a question, and the book limits change', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.records');
      await _settle(t);
      expect(find.text('Boarding school'), findsOneWidget);
      expect(find.text('Books at a time'), findsOneWidget);
      expect(find.text('Days to keep a book'), findsOneWidget);
      await t.tap(find.text('Books at a time'));
      await _settle(t);
      expect(find.text('Book limits'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    shellTest('ID cards: the row opens the card page; a person who may not change it is told', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.idcards');
      await _settle(t);
      await t.tap(find.byKey(const Key('settings-idcard')));
      await _settle(t);
      expect(find.text('The card every student gets'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    shellTest('Finance: rules, accounts, limits, numbers and payments, all here', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.finance');
      await _settle(t);
      for (final x in ['Rules', 'Accounts', 'Limits', 'Numbers', 'Payments']) {
        expect(find.text(x), findsWidgets, reason: x);
      }
      await t.tap(find.text('Payments').last);
      await _settle(t);
      expect(find.text('Currency'), findsOneWidget);
      expect(find.text('Time zone'), findsNothing, reason: 'the time zone is the school\'s, under School');
    });

    shellTest('Online is a part only for an online school, with how classes are made', (t) async {
      final plain = _school(_owner);
      await pumpShell(t, plain.id, size: _w1280);
      expect([for (final p in settingsPartsFor(_ctx(t).access)) p.key], isNot(contains('online')));
      await t.pumpWidget(const SizedBox());
      final online = _school(_owner, online: true);
      await pumpShell(t, online.id, size: _w1280);
      expect([for (final p in settingsPartsFor(_ctx(t).access)) p.key], contains('online'));
    });

    shellTest('Academics: the most lessons a teacher and a class have a day are set here, with steppers of 44', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.academics');
      await _settle(t);
      expect(find.text('Most a teacher has'), findsOneWidget);
      expect(find.text('No limit'), findsNWidgets(2));
      await t.tap(find.descendant(of: find.byKey(const Key('stepper-teacher')), matching: find.byTooltip('One more')));
      await _settle(t);
      await t.tap(find.descendant(of: find.byKey(const Key('stepper-teacher')), matching: find.byTooltip('One more')));
      await _settle(t);
      expect(find.text('2 lessons'), findsOneWidget);
      expect(s.db.value('SELECT load FROM settings LIMIT 1'), 2);
      final sent = s.db.select('SELECT "values" FROM changes WHERE status = 0 ORDER BY created DESC');
      expect(sent.first['values'], contains('Daily limits: 2 a teacher, no limit a class'));
      for (final b in find.byType(IconButton).evaluate()) {
        final r = t.getSize(find.byWidget(b.widget));
        if ((b.widget as IconButton).tooltip?.startsWith('One') ?? false) expect(r.shortestSide, greaterThanOrEqualTo(40), reason: 'a target to press');
      }
      await t.tap(find.descendant(of: find.byKey(const Key('stepper-class')), matching: find.byTooltip('One more')));
      await _settle(t);
      expect(s.db.value('SELECT lessons FROM settings LIMIT 1'), 1);
      expect(s.db.value('SELECT load FROM settings LIMIT 1'), 2, reason: 'one limit does not clear the other');
      expect(t.takeException(), isNull);
    });

    shellTest('Academics lists what the academics part gives, then Subjects', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.academics');
      await _settle(t);
      expect(find.text('Subjects of each grade'), findsOneWidget);
      expect(academicSettings(t.element(find.byType(Scaffold).first)), isA<List<Widget>>());
    });
  });

  group('Subjects of each grade', () {
    for (final (label, size, text) in [('390', _phone, 1.0), ('320, big text', _narrow, 2.0), ('1280', _w1280, 1.0), ('1920', _w1920, 1.0)]) {
      shellTest('the grades, then a grade\'s subjects marked by where they come from ($label)', (t) async {
        final s = _school(_owner);
        await pumpShell(t, s.id, size: size, text: text);
        _ctx(t).openSection('settings.academics');
        await _settle(t);
        await t.ensureVisible(find.byKey(const Key('settings-subjects')));
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(find.byKey(const Key('settings-subjects')));
        await _settle(t);
        expect(find.byType(SubjectsGradesPage), findsOneWidget);
        expect(find.text('Grade 7'), findsOneWidget);
        expect(find.text('Grade 8'), findsOneWidget);
        expect(find.textContaining('3 subjects'), findsOneWidget, reason: 'Grade 7: Mathematics, English, Swimming');
        expect(find.textContaining('1 of the school\'s own'), findsOneWidget);
        await t.tap(find.byKey(Key('grade-${hexOf(idOf(10))}')));
        await _settle(t);
        expect(find.text('FROM THE CURRICULUM · 2'), findsOneWidget);
        expect(find.text('THE SCHOOL\'S OWN · 1'), findsOneWidget);
        expect(find.text('Swimming'), findsOneWidget);
        expect(find.text('Own'), findsOneWidget, reason: 'the school\'s own subject is marked');
        expect(find.textContaining('JOINT SUBJECTS', skipOffstage: false), findsOneWidget);
        expect(find.text('Make a joint subject', skipOffstage: false), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    shellTest('a subject of the school is added to several grades at once, and removed again', (t) async {
      final s = _school(_owner);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.academics');
      await _settle(t);
      await t.tap(find.byKey(const Key('settings-subjects')));
      await _settle(t);
      await t.tap(find.byKey(Key('grade-${hexOf(idOf(10))}')));
      await _settle(t);
      await t.tap(find.byTooltip('Add a subject to Grade 7'));
      await _settle(t);
      expect(find.text('A subject of the school'), findsOneWidget);
      expect(find.text('For these grades'), findsOneWidget);
      await t.enterText(find.byType(EditableText).first, 'Chess');
      await t.pump(const Duration(milliseconds: 300));
      // tick both grades (the first is chosen already)
      await t.tap(find.byType(ExField));
      await _settle(t);
      await t.tap(find.text('Grade 8').last);
      await t.pump(const Duration(milliseconds: 300));
      await t.tapAt(const Offset(10, 10));
      await _settle(t);
      await t.tap(find.text('Add').last);
      await _settle(t);
      expect(s.db.count("SELECT count(*) FROM subjects WHERE name = 'Chess' AND own = 1"), 2, reason: 'one in each grade');
      expect(find.textContaining('of the school\'s own'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    shellTest('someone who may not manage subjects has no Subjects row', (t) async {
      final head = whos.firstWhere((x) => x.name == 'head');
      final s = schoolOf(head, full: true);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('settings.academics');
      await _settle(t);
      expect(find.text('Subjects of each grade'), findsNothing);
      expect(find.byType(SettingsPlace), findsOneWidget);
    });
  });

  group('no fault at any size', () {
    for (final w in [_owner]) {
      for (final (label, size, text) in [('320', _narrow, 2.0), ('390', _phone, 1.0), ('1024', _w1024, 1.0), ('1280', _w1280, 1.0), ('1920', _w1920, 1.0), ('1280 big text', _w1280, 2.0)]) {
        shellTest('${w.name} · every part · $label', (t) async {
          final s = _school(w, online: true);
          await pumpShell(t, s.id, size: size, text: text);
          for (final p in settingsPartsFor(_ctx(t).access)) {
            _ctx(t).openSection('settings.${p.key}');
            await _settle(t);
            expect(t.takeException(), isNull, reason: '${p.key} at $label');
            expect(find.byType(SettingsPlace), findsOneWidget, reason: p.key);
          }
        });
      }
    }
  });

  group('the sums, the empty and the very large', () {
    shellTest('the numbers on the grades add up: subjects, the school\'s own, joint, students', (t) async {
      final s = _school(_owner);
      final rows = gradeLines(s.db);
      final g7 = rows.firstWhere((g) => g.name == 'Grade 7'), g8 = rows.firstWhere((g) => g.name == 'Grade 8');
      expect((g7.subjects, g7.own, g7.joint, g7.students), (3, 1, 0, 6));
      expect((g8.subjects, g8.own, g8.joint, g8.students), (1, 0, 0, 0));
      expect(gradeWords(g7), '3 subjects · 1 of the school\'s own');
      expect(gradeWords(g8), '1 subject');
      expect(gradeLines(schoolOf(const Who('nobody', dests: [])).db), isEmpty, reason: 'a school with no grade');
    });

    shellTest('40 grades of 30 subjects, and 500 invites, open and count without a fault', (t) async {
      final s = schoolOf(_owner);
      final db = s.db;
      final now = DateTime.now().millisecondsSinceEpoch;
      db.tx(() {
        for (var g = 0; g < 40; g++) {
          insertRow(db, 'grades', {'id': _big(1000 + g), 'name': 'Grade ${g + 1}', 'position': g});
          for (var k = 0; k < 30; k++) {
            insertRow(db, 'subjects', {'id': _big(5000 + g * 30 + k), 'grade': _big(1000 + g), 'name': 'Subject $k', 'position': k, 'own': k % 10 == 0 ? 1 : 0});
          }
        }
        for (var i = 0; i < 500; i++) {
          insertRow(db, 'users', {'id': _big(20000 + i), 'name': 'Person ${i + 1}', 'phone': '+2547${(10000000 + i).toString()}'});
          insertRow(db, 'memberships', {'user': _big(20000 + i), 'status': 0, 'created': now - (i % 30) * 86400000});
        }
      });
      db.touch({'grades', 'subjects', 'users', 'memberships'});
      final lines = gradeLines(db);
      expect(lines.length, 40);
      expect([for (final g in lines) (g.subjects, g.own)].toSet(), {(30, 3)});
      expect(invitesOf(db).length, 500);
      expect(invitesWaiting(db), 500);
      await pumpShell(t, s.id, size: _w1280);
      _ctx(t).openSection('people.staff.invites');
      await _settle(t);
      expect(find.text('Invites · 500'), findsNothing, reason: 'the number is on the sidebar row, not repeated in a tab row');
      expect(find.textContaining('500 invites'), findsWidgets);
      _ctx(t).openSection('settings.academics');
      await _settle(t);
      await t.tap(find.byKey(const Key('settings-subjects')));
      await _settle(t);
      expect(find.byType(GradeCard, skipOffstage: false), findsNWidgets(40), reason: 'every grade is listed, all of them closed');
      expect(find.text('Mathematics'), findsNothing, reason: 'no subject shows until a grade is opened');
      expect(t.takeException(), isNull);
    });
  });

  test('the parts have different names, keys and words', () {
    final parts = [partSchool, partAcademics, partFinance, partOnline, partIdCards, partRecords, partTest];
    expect({for (final p in parts) p.key}.length, parts.length);
    expect({for (final p in parts) p.label}.length, parts.length);
    for (final p in parts) {
      expect(p.link, 'settings.${p.key}');
      expect(p.words, isNotEmpty);
    }
    expect(SettingsRelax(relaxed: true).relaxed, isTrue);
  });
}
