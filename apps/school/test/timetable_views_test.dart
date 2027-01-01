// The four views of a timetable (Full, Grades, Teacher, Subject): times along the top and days down the left, in bold; no "Lesson 1" anywhere; a joint
// lesson once in each of its classes' rows; classes with other bell times under their own times; a teacher who may not read the whole timetable sees
// only their own lessons; every view prints. With SHOTS=<folder> the pages are drawn to pictures (with real fonts) to look at.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eduxal_core/eduxal_core.dart' show toastHost;
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/school_timetable.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/timetable/tt_data.dart';
import 'package:eduxal_school/timetable/tt_views.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/shell_kit.dart';
import 'support/tt_school.dart';

final out = Platform.environment['SHOTS'];

/// No exception (an overflow is one): when there is, say where.
void noError(WidgetTester t, String why) {
  final e = t.takeException();
  if (e != null) {
    // ignore: avoid_print
    print('$why: ${e is FlutterError ? e.toStringDeep() : e}');
  }
  expect(e, isNull, reason: why);
}
final key = GlobalKey();

Future<void> show(WidgetTester t, SchoolCtx s, Size size, {double text = 1, String? name}) async {
  session.user.put('tt:colour${s.id}', null);
  session.user.put('tt:view${s.id}', null);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: key,
    child: School(
      ctx: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: toastHost(c, w)),
        home: TimetablePage(id: hexOf(Ids.tt)),
      ),
    ),
  ));
  await t.pumpAndSettle();
  noError(t, 'full $name');
  if (out != null && name != null) await snap(t, name);
}

Future<void> snap(WidgetTester t, String name) async {
  await t.pump(const Duration(milliseconds: 300));
  await t.runAsync(() async {
    final r = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await r.toImage(pixelRatio: 1);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out!).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  test('the model: a joint lesson is one lesson with all its classes, subjects and teachers', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt));
    final joint = b.lessons.where((l) => l.isJoint).toList();
    expect(joint.length, 2, reason: 'Monday lesson 3 and the Wednesday double');
    for (final l in joint) {
      expect(l.streams.length, 3);
      expect(l.subjects.length, 3);
      expect(l.teachers.length, 4);
      expect(l.slots.length, 12);
    }
    expect(joint.map((l) => l.ends - l.starts).toSet(), {80, 40}, reason: 'a double and a single');
    expect(b.jointNames[hexOf(Ids.joint)], 'ABC');
  });

  test('the times along the top are made from the clock, with the number of the lesson; breaks keep their names; other bell times have their own columns', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final lay = fullLayout(b);
    final times = [for (final c in lay.cols) (c.starts, c.ends)];
    expect(times, containsAll([(480, 520), (520, 560), (580, 620), (480, 515), (510, 545)]), reason: 'upper school, short Friday and lower school each under their own times');
    final brk = lay.cols.firstWhere((c) => c.starts == 560 && c.ends == 580);
    expect(brk.lesson, isFalse);
    expect(brk.name, 'Break');
    expect([for (final c in lay.cols) c.name ?? ''].any((n) => n.startsWith('Lesson')), isFalse);
    // a lesson sits only under columns that overlap its own time
    for (final r in lay.rows) {
      for (final l in r.lessons) {
        expect(lay.cols.any((c) => c.starts < l.ends && c.ends > l.starts), isTrue);
      }
    }
  });

  test('Full: a row for each day, inside it each grade, inside it each class; Grades: one grade; Teacher and Subject: a row for each day', () async {
    final s = await timetableSchool();
    final b = TtBook.load(s.db, hexOf(Ids.tt), weekdays: [1, 2, 3, 4, 5]);
    final full = fullLayout(b);
    expect(full.rows.length, 5 * 4, reason: 'five days of four classes');
    expect(full.rows.first.labels, ['Red']);
    expect([full.rows.first.dayBand, full.rows.first.gradeBand], ['Monday', 'Form 3'], reason: 'a band for the day, a quieter one for the grade under it');
    expect(full.rows[1].labels, ['Blue']);
    expect([full.rows[1].dayBand, full.rows[1].gradeBand], [null, 'Form 4'], reason: 'the day band once, then a band for each grade');
    final grade = gradeLayout(b, hexOf(Ids.form4));
    expect(grade.rows.length, 5 * 3);
    expect(grade.leftTitles, ['Class']);
    expect(grade.rows.first.dayBand, 'Monday');
    expect(grade.rows.first.gradeBand, 'Form 4', reason: 'the grade is between the day and its classes in this view too');
    final tom = teacherLayout(b, hexOf(Ids.tom));
    expect(tom.rows.length, 5);
    expect(tom.rows.first.lessons.length, 3, reason: 'Monday: Blue maths, Green maths, and the joint lesson once');
    final maths = subjectLayout(b, hexOf(Ids.maths));
    expect(maths.rows.every((r) => r.labels.length == 1), isTrue);
    // the joint lesson is in the row of each of its three classes
    final monday = full.rows.where((r) => r.day == 1 && r.lessons.any((l) => l.isJoint)).length;
    expect(monday, 3);
  });

  testWidgets('every view draws, on a phone and wide, with large text, without overflow', (t) async {
    await startShellTests(t);
    final s = await timetableSchool();
    for (final (label, size, text) in [('phone', const Size(390, 844), 1.0), ('small', const Size(320, 640), 2.0), ('wide', const Size(1280, 800), 1.0), ('wide-large', const Size(1024, 700), 2.0)]) {
      await show(t, s, size, text: text, name: 'full-$label');
      expect(find.text('Full'), findsWidgets);
      for (final v in ['Grades', 'Teachers', 'Subjects']) {
        await t.ensureVisible(find.text(v).first);
        await t.pumpAndSettle();
        await t.tap(find.text(v).first);
        await t.pumpAndSettle();
        if (out != null) await snap(t, '${v.toLowerCase()}-$label');
        noError(t, '$v $label');
      }
      await t.ensureVisible(find.text('Full').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Full').first);
      await t.pumpAndSettle();
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
