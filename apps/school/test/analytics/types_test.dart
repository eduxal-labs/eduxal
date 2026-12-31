// The analysis and the exam types, worked out by hand: a consolidated exam and a year average are lines without papers and are never counted beside the exams they are
// made of; a supplementary exam is about the students on its list only and is set against nothing; an absence of an exam the school keeps itself is an absence.
import 'package:eduxal_school/analytics/compare.dart';
import 'package:eduxal_school/analytics/dataset.dart';
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/insights.dart';
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/model.dart';
import 'package:eduxal_school/analytics/rights.dart';
import 'package:eduxal_school/analytics/series.dart';
import 'package:eduxal_school/analytics/student.dart';
import 'package:eduxal_school/analytics/ui/analysis_page.dart';
import 'package:eduxal_school/analytics/ui/env.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../exams/exam_school.dart';
import '../exams/types_kit.dart';
import '../support/harness.dart';
import '../support/shots.dart';

const g7 = 'g7', blue = 'blue', maths = 'maths', english = 'english';
const kids = ['amina', 'brian', 'cate', 'david'];

/// Term 1 with an opener and an end term of 100 marks in Mathematics and English, a consolidated exam (40% and 60%), a supplementary exam of the end term for Brian
/// (Mathematics) and David (Mathematics, missed again), and a year average of the consolidated exam and an exam of term 2.
///            opener M/E    end M/E      consolidated M                 consolidated E
/// amina      80 / 60       70 / 90      .4x80+.6x70 = 74              .4x60+.6x90 = 78        mean 76
/// brian      50 / 70       30 / 60      after the second chance (55): .4x50+.6x55 = 53   64   mean 58.5
/// cate       60 / 40       90 / 80      78                            64                      mean 71
/// david      40 / 50       abs / 45     none (too little there)       47                      mean 47
Dataset school() {
  const e = [('op', 'Opener', 10), ('en', 'End term', 30), ('t2', 'End of term 2', 130)];
  APaper p(String x, String s) => APaper('$x-$s', x, g7, s, 100);
  final sit = <ASitting>[];
  void marks(String exam, String who, int? m, int? en) {
    if (m != null) sit.add(ASitting(who, '$exam-$maths', m));
    if (en != null) sit.add(ASitting(who, '$exam-$english', en));
  }

  marks('op', 'amina', 80, 60);
  marks('op', 'brian', 50, 70);
  marks('op', 'cate', 60, 40);
  marks('op', 'david', 40, 50);
  marks('en', 'amina', 70, 90);
  marks('en', 'brian', 30, 60);
  marks('en', 'cate', 90, 80);
  marks('en', 'david', null, 45);
  marks('t2', 'amina', 60, 60);
  marks('t2', 'brian', 60, 60);
  marks('t2', 'cate', 60, 60);
  marks('t2', 'david', 60, 60);
  sit.add(const ASitting('brian', 'su-$maths', 55));
  return Dataset(
    students: [for (final (i, k) in kids.indexed) AStudent(k, '${k[0].toUpperCase()}${k.substring(1)}', i, i % 2)],
    grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
    classes: const [AClass(blue, '7 Blue', g7, 2026)],
    subjects: const [ASubject(maths, 'Mathematics', g7, 0), ASubject(english, 'English', g7, 1)],
    terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100), ATerm('t2', 'Term 2', 2026, 2, 101, 200)],
    exams: [
      for (final (id, name, at) in e) AExam(id, name, id == 't2' ? 't2' : 't1', at, 4),
      const AExam('co', 'Term 1 result', 't1', 40, 4, type: 2, sources: ['op', 'en'], weights: [4000, 6000]),
      const AExam('su', 'End term again', 't1', 35, 3, type: 3, sources: ['en'], weights: [0]),
      const AExam('ye', 'Year 2026', 't2', 140, 3, type: 4, sources: ['co', 't2'], weights: [5000, 5000]),
    ],
    papers: [for (final (id, _, _) in e) ...[p(id, maths), p(id, english)], p('su', maths)],
    placements: [for (final k in kids) APlacement(blue, k, 0, null)],
    scales: {'cbc': Scale(const [Band('A', 'A', 7000, 10000, 3, 0), Band('B', 'B', 5000, 6999, 2, 1), Band('C', 'C', 0, 4999, 1, 2)])},
    absences: {'david|en-$maths', 'david|su-$maths'},
    takers: const {'su': {'brian|$maths', 'david|$maths'}},
    marks: const {
      'co': [
        AMark('amina', maths, 7400), AMark('amina', english, 7800), AMark('brian', maths, 5300), AMark('brian', english, 6400),
        AMark('cate', maths, 7800), AMark('cate', english, 6400), AMark('david', maths, null), AMark('david', english, 4700),
      ],
      'su': [
        AMark('amina', maths, 7000, first: 7000), AMark('brian', maths, 5500, first: 3000, second: 5500), AMark('cate', maths, 9000, first: 9000), AMark('david', maths, null),
      ],
      'ye': [AMark('amina', maths, 6700), AMark('amina', english, 6900)],
    },
    sittings: sit,
  );
}

String hexOf0(List<int> v) => v.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('a consolidated exam: the marks worked out are the lines; mean, position and grade like its report card; what could not be worked out is said', () {
    final g = Lens(school()).grade('co', g7)!;
    expect(g.blend, isTrue);
    expect({for (final s in g.students) s.student.id: s.mean}, {'amina': 7600, 'brian': 5850, 'cate': 7100, 'david': 4700});
    expect({for (final s in g.students) s.student.id: s.rank}, {'amina': 1, 'cate': 2, 'brian': 3, 'david': 4});
    expect(g.byStudent['amina']!.band!.label, 'A');
    expect(g.stat.mean, closeTo((7600 + 5850 + 7100 + 4700) / 4, 0.01));
    // David's Mathematics: no mark, never 0
    expect(g.byStudent['david']!.lines.keys, [english]);
    expect(g.missingMarks, 1);
    expect(g.absentPapers, 0);
    expect(g.missingShare, closeTo(1 / 8, 0.0001));
    expect(g.subjects[maths]!.grade.stat.n, 3);
    expect(g.subjects[maths]!.byPaper, isEmpty);
    expect(g.subjects[maths]!.outOf, isNull);
    final said = gradeInsights(Lens(school()), 'co', g7, reach: Reach(everything: true), limit: 40).map((i) => i.text).join('\n');
    expect(said, contains('1 mark could not be worked out'));
    expect(said, isNot(contains('still missing')));
  });

  test('over time and against the exam before nothing counts twice', () {
    final lens = Lens(school());
    expect(lens.examsOfGrade(g7).map((e) => e.id), ['op', 'en', 't2']);
    expect(lens.before('en', g7)!.id, 'op');
    expect(lens.before('t2', g7)!.id, 'en', reason: 'not the supplementary or the consolidated exam between them');
    expect(lens.before('co', g7), isNull, reason: 'a consolidated exam is not set against its own parts');
    expect(lens.before('su', g7), isNull);
    expect(lens.lastYear('su', g7), isNull);
    expect(lens.history('amina').map((p) => p.exam.id), ['op', 'en', 't2']);
    // the term as the school's term report has it: the written exams only. Amina: M (80+70)/2 = 75, E (60+90)/2 = 75
    expect(termMeans(lens, 't1', g7)['amina'], 7500);
    // Brian: M 40, E 65; his second chance and the consolidated exam do not come in
    expect(termMeans(lens, 't1', g7)['brian'], 5250);
    expect(lens.comparable(g7).map((e) => e.id), ['op', 'en', 'co', 't2', 'ye'], reason: 'a supplementary exam is not put beside others');
  });

  test('the next consolidated exam is set against the one before it, and one whose parts are not here stands on its own', () {
    final d = Dataset(
      students: const [AStudent('amina', 'Amina', 1, 1)],
      grades: const [AGrade(g7, 'Grade 7', 7, 'cbc')],
      classes: const [AClass(blue, '7 Blue', g7, 2026)],
      subjects: const [ASubject(maths, 'Mathematics', g7, 0)],
      terms: const [ATerm('t1', 'Term 1', 2026, 1, 0, 100), ATerm('t2', 'Term 2', 2026, 2, 101, 200)],
      exams: const [AExam('c1', 'Term 1 result', 't1', 40, 4, type: 2), AExam('c2', 'Term 2 result', 't2', 140, 4, type: 2, sources: ['gone'], weights: [10000])],
      placements: const [APlacement(blue, 'amina', 0, null)],
      marks: const {'c1': [AMark('amina', maths, 5000)], 'c2': [AMark('amina', maths, 6000)]},
    );
    final lens = Lens(d);
    expect(lens.before('c2', g7)!.id, 'c1');
    expect(lens.history('amina').map((p) => p.exam.id), ['c1', 'c2']);
  });

  test('a supplementary exam: only those on its list, no positions, the first beside the second mark', () {
    final ds = school();
    final lens = Lens(ds);
    final g = lens.grade('su', g7)!;
    expect(g.students.map((s) => s.student.id).toSet(), {'brian', 'david'});
    expect(g.missingMarks, 0, reason: 'nobody else was to sit it, and David was absent');
    expect(g.absentPapers, 1);
    expect(g.byStudent['brian']!.rank, isNull);
    expect(g.byStudent['brian']!.gradeRank, isNull);
    expect(g.classes[blue]!.place, isNull);
    final sc = secondChance(ds, g);
    expect((sc.rows.length, sc.sat, sc.absent, sc.waiting, sc.raised, sc.lowered), (2, 1, 1, 0, 1, 0));
    expect((sc.firstMean, sc.secondMean), (3000.0, 5500.0));
    final said = gradeInsights(lens, 'su', g7, reach: Reach(everything: true), limit: 40).map((i) => i.text).join('\n');
    expect(said, contains('1 of 2 second chances has a mark, 1 was missed.'));
    expect(said, contains('25 points higher'));
    expect(said, isNot(contains('mean of Grade 7')));
    // the first exam keeps its own mark
    expect(lens.grade('en', g7)!.byStudent['brian']!.lines[maths]!.score, 3000);
    // someone who sees nothing is told nothing
    expect(gradeInsights(lens, 'su', g7, reach: Reach()), isEmpty);
  });

  test('a student\'s line ends at the last exam the chosen one is made of', () {
    final ds = school();
    final all = staffHistory(Lens(ds), 'brian');
    expect(all.map((p) => p.exam.id), ['op', 'en', 't2']);
    expect(historyUpTo(all, ds.exam('co')).map((p) => p.exam.id), ['op', 'en']);
    expect(historyUpTo(all, ds.exam('su')).map((p) => p.exam.id), ['op', 'en']);
    expect(historyUpTo(all, ds.exam('op')).map((p) => p.exam.id), ['op']);
  });

  test('a family: a consolidated exam is a point only when the cards of its parts are not out', () {
    AReport card(String id, String exam, int mean) => AReport(id, 'amina', exam, blue, mean, null, null, null, true, {maths: (mean, null)});
    Dataset with_(List<AReport> cards) {
      final d = school();
      return Dataset(students: d.students, grades: d.grades, classes: d.classes, subjects: d.subjects, terms: d.terms, exams: d.exams, placements: d.placements, scales: d.scales, reports: cards);
    }

    expect(familyHistory(with_([card('1', 'op', 7000), card('2', 'en', 8000), card('3', 'co', 7600), card('4', 'su', 8000), card('5', 'ye', 7000)]), 'amina').map((p) => p.exam.id), ['op', 'en']);
    expect(familyHistory(with_([card('3', 'co', 7600)]), 'amina').map((p) => p.exam.id), ['co']);
  });

  group('from the tables on the device', () {
    Future<TypesSchool> filled() async {
      final x = await typesSchool();
      final db = x.s.db;
      // the end term is an exam with papers whose marks are here, kept by the school itself: Blue 4 was absent from Mathematics
      final pm = nextId(), pe = nextId();
      insertRow(db, 'papers', {'id': pm, 'exam': x.end, 'grade': X.form4, 'subject': X.maths4, 'marks': 100, 'name': 'Paper A'});
      insertRow(db, 'papers', {'id': pe, 'exam': x.end, 'grade': X.form4, 'subject': X.english4, 'marks': 100});
      for (final (i, m, e) in [(0, 75, 80), (1, 50, 70), (2, 90, 60)]) {
        insertRow(db, 'results', {'student': x.kid(i), 'item': pm, 'kind': 2, 'score': m, 'marker': 1, 'status': 1, 'updated': 1});
        insertRow(db, 'results', {'student': x.kid(i), 'item': pe, 'kind': 2, 'score': e, 'marker': 1, 'status': 1, 'updated': 1});
      }
      insertRow(db, 'exam_entries', {'student': x.kid(3), 'paper': pm, 'absent': 1, 'staff': X.office, 'at': 1, 'changes': 1});
      insertRow(db, 'results', {'student': x.kid(3), 'item': pe, 'kind': 2, 'score': 25, 'marker': 1, 'status': 1, 'updated': 1});
      final c = blendExam(x, 'Term 1 result');
      for (final (i, m) in [(0, 7450), (1, 5300), (2, 8625), (3, 2500)]) {
        insertRow(db, 'exam_marks', {'exam': c, 'student': x.kid(i), 'subject': X.maths4, 'mark': m, 'worked': m, 'flags': 0, 'changed': 0, 'changes': 0, 'updated': 1});
      }
      // a second chance for Blue 2 in Mathematics
      final su = nextId(), ps = nextId();
      insertRow(db, 'exams', {'id': su, 'name': 'End term again', 'term': X.term, 'starts': 40, 'ends': 41, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 2, 'type': 3});
      insertRow(db, 'exam_rules', {'exam': su, 'type': 3, 'base': x.end, 'count': 2, 'below': 5500, 'staff': X.office, 'created': 1, 'updated': 1});
      insertRow(db, 'exam_takers', {'exam': su, 'student': x.kid(1), 'subject': X.maths4, 'why': 2, 'staff': X.office, 'created': 1});
      insertRow(db, 'papers', {'id': ps, 'exam': su, 'grade': X.form4, 'subject': X.maths4, 'marks': 50});
      insertRow(db, 'results', {'student': x.kid(1), 'item': ps, 'kind': 2, 'score': 32, 'marker': 1, 'status': 1, 'updated': 1});
      insertRow(db, 'exam_marks', {'exam': su, 'student': x.kid(1), 'subject': X.maths4, 'mark': 6400, 'worked': 6400, 'first': 5000, 'second': 6400, 'flags': 4, 'changed': 0, 'changes': 0, 'updated': 1});
      db.touch({'papers', 'results', 'exam_entries', 'exam_marks', 'exams', 'exam_rules', 'exam_takers'});
      return x;
    }

    test('types, sources, lists and the absences of a kept exam are read', () async {
      final x = await filled();
      final ds = loadDataset(x.s.db);
      final lens = Lens(ds);
      final grade = hexOf(X.form4), m = hexOf(X.maths4);
      final end = lens.grade(x.endHex, grade)!;
      final kid4 = end.byStudent[hexOf(x.kid(3))]!;
      expect((kid4.absent, kid4.missing, kid4.mean), (1, 0, 2500), reason: 'absent in an exam the school keeps is absent, not a missing mark and not 0');
      expect(end.subjects[m]!.paperNames.values, ['Paper A']);
      final blend = ds.exams.firstWhere((e) => e.type == 2);
      expect(blend.sources, [x.openerHex, x.midHex, x.endHex]);
      expect(blend.weights, [2000, 3000, 5000]);
      expect(lens.grade(blend.id, grade)!.byStudent[hexOf(x.kid(2))]!.mean, 8625);
      final su = ds.exams.firstWhere((e) => e.type == 3);
      final sc = secondChance(ds, lens.grade(su.id, grade)!);
      expect([for (final r in sc.rows) (r.student, r.first, r.second, r.counts)], [(hexOf(x.kid(1)), 5000, 6400, 6400)]);
    });

    testWidgets('every part of the page works for a consolidated and a supplementary exam, phone and wide, text 1 and 2', (t) async {
      await loadFonts(t);
      final x = await filled();
      final ds = loadDataset(x.s.db);
      for (final type in [2, 3]) {
        final exam = ds.exams.firstWhere((e) => e.type == type).id;
        for (final (w, text) in [(390.0, 1.0), (390.0, 2.0), (1280.0, 1.0)]) {
          for (final tab in PageTab.values) {
            await t.pumpWidget(const SizedBox());
            await shoot(t, x.s, AnalysisPage(exam: exam, tab: tab, cls: tab == PageTab.overview ? null : hexOf0(X.blue), student: tab == PageTab.student ? hexOf0(x.kid(1)) : null), Size(w, w < 500 ? 3000 : 2200), 'type${type}_${tab.name}_${w.round()}', text: text, write: text == 1, waits: 6);
            expect(t.takeException(), isNull, reason: 'type $type ${tab.name} at $w x$text');
          }
        }
        await t.pumpWidget(const SizedBox());
        await shoot(t, x.s, AnalysisPage(exam: exam), const Size(1280, 2200), 'x', write: false, waits: 6);
        expect(find.text('Topics'), type == 2 ? findsNothing : findsWidgets, reason: 'a consolidated exam has no questions');
        expect(find.text('Compare'), type == 3 ? findsNothing : findsWidgets, reason: 'a supplementary exam is set against nothing');
        expect(find.text('Attention'), type == 3 ? findsNothing : findsWidgets);
        if (type == 2) expect(find.textContaining('worked out from Opener (20%), Mid term (30%), End term (50%)'), findsOneWidget);
        if (type == 3) {
          expect(find.textContaining('a second chance for End term'), findsOneWidget);
          expect(find.text('Counts 64.0%'), findsOneWidget);
        }
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}
