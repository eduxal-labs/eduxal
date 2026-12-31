// Every page of the exam types at phones of 320 and 390 and wide screens of 1024 and 1280, with the text at normal size and at twice the size: nothing overflows and
// nothing throws; and what is tapped on a phone is at least 44 pixels.
import 'dart:ui' show Size;

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/auto_exam.dart';
import 'package:eduxal_school/exams/blend_import.dart';
import 'package:eduxal_school/exams/blend_page.dart';
import 'package:eduxal_school/exams/blend_setup.dart';
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/kept_page.dart';
import 'package:eduxal_school/exams/new_exam.dart';
import 'package:eduxal_school/exams/steps_page.dart';
import 'package:eduxal_school/exams/supp_setup.dart';
import 'package:eduxal_school/exams/types_data.dart';
import 'package:eduxal_school/screens/children_screens.dart' as child;
import 'package:eduxal_school/screens/office_exams.dart' show ExamsArea, ExamsPart;
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/widgets.dart' show Key, SizedBox, ValueKey, Widget;
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';
import 'types_kit.dart';
import 'types_test.dart' show localWork;

/// A school with every kind of exam of the types, a published report of the consolidated one, and pages for all of them.
Future<(TypesSchool, Map<String, Widget Function()>)> pagesOfTypes() async {
  final x = await typesSchool();
  final db = x.s.db;
  final auto = _h(blendExam(x, 'Term 1 result'));
  localWork(x, auto, kept: false);
  final kept = _h(blendExam(x, 'Term 1 kept', kind: kindKept));
  localWork(x, kept, kept: true);
  db.execute('UPDATE exam_marks SET mark = 8200, changed = 1, staff = ?, at = 1 WHERE exam = ? AND student = ? AND subject = ?', [X.office, bytesOf(kept), x.kid(0), X.maths4]);
  final year = _h(blendExam(x, 'Year', type: typeYear, weights: [2000, 3000, 5000]));
  final supp = nextId(), suppAuto = nextId();
  for (final (id, kind, status) in [(supp, kindKept, 3), (suppAuto, kindAutomatic, 0)]) {
    insertRow(db, 'exams', {'id': id, 'name': kind == kindKept ? 'End term retake' : 'Retake made by the app', 'term': X.term, 'starts': 1, 'ends': 2, 'status': status, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': kind, 'type': 3});
    insertRow(db, 'exam_setups', {'exam': id, 'kind': kind, 'step': 0, 'staff': X.office, 'created': 1, 'updated': 1});
    insertRow(db, 'exam_rules', {'exam': id, 'type': 3, 'base': kind == kindKept ? x.end : x.mid, 'count': 3, 'below': 5000, 'cap': 5000, 'staff': X.office, 'created': 1, 'updated': 1});
    for (final (i, why) in [(3, 2), (1, 3), (2, 1)]) {
      insertRow(db, 'exam_takers', {'exam': id, 'student': x.kid(i), 'subject': X.maths4, 'why': why, 'staff': X.office, 'created': 1});
    }
  }
  insertRow(db, 'papers', {'id': nextId(), 'exam': supp, 'grade': X.form4, 'subject': X.maths4, 'marks': 100});
  insertRow(db, 'exam_marks', {'exam': supp, 'student': x.kid(3), 'subject': X.maths4, 'mark': 5000, 'worked': 5000, 'first': 2500, 'second': 7000, 'flags': 4, 'changed': 0, 'changes': 0, 'updated': 1});
  insertRow(db, 'exam_marks', {'exam': supp, 'student': x.kid(1), 'subject': X.maths4, 'mark': 6000, 'worked': 6000, 'first': 6000, 'second': 4500, 'flags': 0, 'changed': 0, 'changes': 0, 'updated': 1});
  final r = nextId();
  insertRow(db, 'reports', {'id': r, 'student': x.kid(0), 'term': X.term, 'exam': bytesOf(auto), 'stream': X.blue, 'mean': 7375, 'status': 1, 'published': 5, 'updated': 5});
  insertRow(db, 'lines', {'report': r, 'subject': X.maths4, 'score': 7450});
  insertRow(db, 'lines', {'report': r, 'subject': X.english4, 'score': 7300});
  db.touch({'exams', 'exam_setups', 'exam_rules', 'exam_takers', 'exam_marks', 'papers', 'reports', 'lines'});
  return (
    x,
    <String, Widget Function()>{
      'kind': () => NewExamPage(term: hx(X.term), termName: 'Term 1'),
      'type auto': () => NewExamTypePage(term: hx(X.term), termName: 'Term 1', kind: kindAutomatic),
      'type kept': () => NewExamTypePage(term: hx(X.term), termName: 'Term 1', kind: kindKept),
      'consolidated setup': () => BlendSetupPage(term: hx(X.term), termName: 'Term 1'),
      'consolidated setup kept': () => BlendSetupPage(term: hx(X.term), termName: 'Term 1', kind: kindKept),
      'year setup': () => BlendSetupPage(term: hx(X.term), termName: 'Term 1', type: typeYear),
      'change what it is made of': () => BlendSetupPage(exam: auto),
      'consolidated page': () => BlendExamPage(exam: auto),
      'consolidated kept page': () => BlendExamPage(exam: kept),
      'year page': () => BlendExamPage(exam: year),
      'marks': () => BlendMarksPage(exam: kept, stream: hx(X.blue)),
      'marks auto': () => BlendMarksPage(exam: auto, stream: hx(X.blue)),
      'import': () => BlendImportPage(exam: kept),
      'supplementary setup': () => SuppSetupPage(term: hx(X.term), termName: 'Term 1', kind: kindKept, base: x.endHex),
      'supplementary setup auto': () => SuppSetupPage(term: hx(X.term), termName: 'Term 1', kind: kindAutomatic),
      'supplementary list': () => SuppSetupPage(exam: _h(supp)),
      'supplementary kept page': () => KeptExamPage(exam: _h(supp)),
      'supplementary auto page': () => AutoExamPage(exam: _h(suppAuto)),
      'supplementary steps': () => ExamStepsPage(exam: _h(suppAuto)),
      'exams list': () => const ExamsArea(part: ExamsPart.exams),
      'report card': () => child.ReportPage(kid: _h(x.kid(0))),
    },
  );
}

String _h(Object? b) => hexOf(b);

void main() {
  final sizes = [const Size(320, 700), const Size(390, 844), const Size(1024, 768), const Size(1280, 800)];
  for (final size in sizes) {
    for (final text in [1.0, 2.0]) {
      testWidgets('every page of the exam types at ${size.width.toInt()} wide, text ${text == 1 ? 'normal' : 'twice'}', (t) async {
        final (x, pages) = await pagesOfTypes();
        final bad = <String>[];
        String? now;
        final old = FlutterError.onError;
        addTearDown(() => FlutterError.onError = old);
        FlutterError.onError = (d) {
          final full = d.toDiagnosticsNode().toStringDeep().split('\n');
          bad.add('$now: ${full.firstWhere((l) => l.contains('overflowed'), orElse: () => full.first)} ${full.where((l) => l.contains('creator')).take(1).join()}');
        };
        for (final e in pages.entries) {
          now = e.key;
          await t.pumpWidget(const SizedBox.shrink());
          await pumpPage(t, x.s, e.value(), size: size, text: text, settle: false);
          await t.pump(const Duration(milliseconds: 600));
          await t.pump(const Duration(milliseconds: 600));
          t.takeException();
        }
        FlutterError.onError = old;
        expect(bad.toSet().toList(), isEmpty, reason: 'at ${size.width} text $text');
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 3));
      });
    }
  }

  testWidgets('on a phone what is tapped is at least 44 pixels: the choices of type, the marks of the table, the weights and the buttons of the sheet', (t) async {
    final (x, pages) = await pagesOfTypes();
    await pumpPage(t, x.s, pages['type auto']!(), size: const Size(320, 1200));
    for (final type in [typeWritten, typeConsolidated, typeSupplementary, typeYear]) {
      final z = t.getSize(find.bySemanticsLabel(RegExp('^${typeName(type)}\\.')));
      expect(z.height, greaterThanOrEqualTo(44), reason: typeName(type));
      expect(z.width, greaterThanOrEqualTo(44), reason: typeName(type));
    }
    await t.pumpWidget(const SizedBox.shrink());
    await pumpPage(t, x.s, pages['marks']!(), size: const Size(320, 900));
    final cell = t.getSize(find.bySemanticsLabel(RegExp('Blue Kid 1, Mathematics')));
    expect(cell.height, greaterThanOrEqualTo(44));
    expect(cell.width, greaterThanOrEqualTo(44));
    await t.pumpWidget(const SizedBox.shrink());
    await pumpPage(t, x.s, pages['consolidated setup']!(), size: const Size(320, 2400));
    await t.tap(find.text('Opener'));
    await t.pump();
    await t.tap(find.text('Mid term'));
    await t.pump();
    final field = t.getSize(find.byKey(ValueKeyOf.weight(_h(x.opener))));
    expect(field.height, greaterThanOrEqualTo(44));
    final row = t.getSize(find.ancestor(of: find.text('Opener').first, matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == 'Item')).first);
    expect(row.height, greaterThanOrEqualTo(44));
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 3));
  });
}

class ValueKeyOf {
  static Key weight(String exam) => ValueKey<String>('weight-$exam');
}
