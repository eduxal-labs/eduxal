// The sums of the exam types on the device, against examples worked out by hand (the same as the school's own test, services/school/test/examtypes.mjs). Marks are hundredths
// of a percent: 7450 is 74.50%.
import 'dart:typed_data';

import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/exams/types_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'exam_school.dart';
import 'kit.dart';

int _n = 5000;
Uint8List _id() => eid(_n++);

/// A written exam as the school derives it: a report for each student with a line for each subject given.
Uint8List writtenExam(Db db, String name, Map<int, Map<String, int>> marks, Map<String, List<dynamic>> who, {int status = 3, Uint8List? term, int type = 1}) {
  final id = _id();
  insertRow(db, 'exams', {'id': id, 'name': name, 'term': term ?? X.term, 'starts': 1, 'ends': 2, 'status': status, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 2, if (type != 1) 'type': type});
  for (final e in marks.entries) {
    final r = _id();
    insertRow(db, 'reports', {'id': r, 'student': who['Blue']![e.key], 'term': term ?? X.term, 'exam': id, 'stream': X.blue, 'status': 0, 'updated': 1});
    for (final s in e.value.entries) {
      insertRow(db, 'lines', {'report': r, 'subject': s.key == 'maths' ? X.maths4 : X.english4, 'score': s.value});
    }
  }
  db.touch({'exams', 'reports', 'lines'});
  return id;
}

void main() {
  test('weights: equal at first, adding up to a whole; typed percents', () {
    expect(equalWeights(3), [3334, 3333, 3333]);
    expect(equalWeights(2), [5000, 5000]);
    expect(equalWeights(4).fold<int>(0, (a, b) => a + b), whole);
    expect(equalWeights(7).fold<int>(0, (a, b) => a + b), whole);
    expect(parseWeight('33.34'), 3334);
    expect(parseWeight('20'), 2000);
    expect(parseWeight('20%'), 2000);
    expect(parseWeight('20,5'), 2050);
    expect(parseWeight('abc'), isNull);
    expect(parseWeight('101'), isNull);
    expect(weightText(3334), '33.34');
    expect(weightText(2000), '20');
    expect(markText(7450), '74.5%');
    expect(markText(7500), '75%');
    expect(markText(null), '—');
  });

  test('a consolidated exam: weights 20, 30 and 50 percent worked out by hand', () {
    final s = [const Source('a', 2000), const Source('b', 3000), const Source('c', 5000)];
    // (8000*2000 + 7000*3000 + 7500*5000) / 10000 = 7450
    final k1 = blendOne(s, [8000, 7000, 7500]);
    expect((k1.worked, k1.flags), (7450, 0));
    // (5000*2000 + 6000*3000 + 5000*5000) / 10000 = 5300
    expect(blendOne(s, [5000, 6000, 5000]).worked, 5300);
    // no opener mark: it is not a zero, the weights 3000 and 5000 are scaled up: (8000*3000 + 9000*5000) / 8000 = 8625
    final k3 = blendOne(s, [null, 8000, 9000]);
    expect((k3.worked, k3.flags), (8625, flagScaled));
    // only the end: 50% of the weights is the least that counts by default
    final k4 = blendOne(s, [null, null, 2500]);
    expect((k4.worked, k4.flags), (2500, flagScaled));
    // a mark in the opener only carries 20%: too little to count
    final little = blendOne(s, [8000, null, null]);
    expect((little.worked, little.flags), (null, flagLittle));
    expect(blendOne(s, [null, null, null]).worked, isNull);
    // the school needs every mark: one missing gives none
    expect(blendOne(s, [null, 8000, 9000], missing: missingAll).worked, isNull);
    expect(blendOne(s, [8000, 7000, 7500], missing: missingAll).worked, 7450);
    // the least that counts is the school's: 60% leaves the end alone (50%) without a mark and keeps 80%
    expect(blendOne(s, [null, null, 2500], least: 60).worked, isNull);
    expect(blendOne(s, [null, 8000, 9000], least: 60).worked, 8625);
    // equal weights: (8000*3334 + 7000*3333 + 7500*3333) / 10000 = 7500.05
    expect(blendOne([const Source('a', 3334), const Source('b', 3333), const Source('c', 3333)], [8000, 7000, 7500]).worked, 7500);
    // the parts are kept: each source, its mark and its weight
    expect([for (final p in k3.parts) (p.mark, p.weight)], [(null, 2000), (8000, 3000), (9000, 5000)]);
  });

  test('a supplementary mark: replaces, the better of both, or up to a pass mark at most', () {
    // first 2500, second 7000, pass mark 5000
    expect(supplementOne(2500, 7000, countReplace, 5000), 7000);
    expect(supplementOne(2500, 7000, countBetter, 5000), 7000);
    expect(supplementOne(2500, 7000, countCapped, 5000), 5000);
    // first 6000, second 4500
    expect(supplementOne(6000, 4500, countReplace, 5000), 4500, reason: 'replaces even when lower');
    expect(supplementOne(6000, 4500, countBetter, 5000), 6000);
    expect(supplementOne(6000, 4500, countCapped, 5000), 6000, reason: 'never lowers the first mark');
    // absent the first time: the second is all there is (capped by the pass mark when it is that way)
    expect(supplementOne(null, 7000, countReplace, 5000), 7000);
    expect(supplementOne(null, 7000, countBetter, 5000), 7000);
    expect(supplementOne(null, 7000, countCapped, 5000), 5000);
    // no second mark yet: the first stands
    expect(supplementOne(2500, null, countReplace, 5000), 2500);
    expect(supplementOne(null, null, countBetter, 5000), isNull);
  });

  test('marks of a consolidated exam from exams in the school, a second chance flowing in, and what cannot be put together', () async {
    final (s, who) = await examSchool();
    final db = s.db;
    // Opener: K1 8000 K2 5000; Mid: K1 7000 K2 6000 K3 8000; End: K1 7500 K2 5000 K3 9000 K4 2500 (maths); the same shape for English in the Opener of K1
    final opener = writtenExam(db, 'Opener', {0: {'maths': 8000, 'english': 6000}, 1: {'maths': 5000}}, who);
    final mid = writtenExam(db, 'Mid', {0: {'maths': 7000}, 1: {'maths': 6000}, 2: {'maths': 8000}}, who);
    final end = writtenExam(db, 'End', {0: {'maths': 7500}, 1: {'maths': 5000}, 2: {'maths': 9000}, 3: {'maths': 2500}}, who);
    final sources = [Source(hexOf(opener), 2000), Source(hexOf(mid), 3000), Source(hexOf(end), 5000)];
    String k(int i) => '${hexOf(who['Blue']![i])}|${hexOf(X.maths4)}';
    var m = blendMarks(db, sources);
    expect([for (var i = 0; i < 4; i++) m[k(i)]!.worked], [7450, 5300, 8625, 2500]);
    expect([for (var i = 0; i < 4; i++) m[k(i)]!.flags], [0, 0, flagScaled, flagScaled]);
    // English: only the opener has it: too little to count
    final eng = m['${hexOf(who['Blue']![0])}|${hexOf(X.english4)}']!;
    expect((eng.worked, eng.flags), (null, flagLittle));
    // a second chance for the End: K4 gets 7000 (rows as the school keeps them)
    final supp = _id();
    insertRow(db, 'exams', {'id': supp, 'name': 'Retake', 'term': X.term, 'starts': 3, 'ends': 4, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 2, 'type': 3});
    insertRow(db, 'exam_rules', {'exam': supp, 'type': 3, 'base': end, 'count': 2, 'below': 5000, 'cap': 5000, 'staff': X.office, 'created': 1, 'updated': 1});
    for (var i = 0; i < 4; i++) {
      insertRow(db, 'exam_marks', {'exam': supp, 'student': who['Blue']![i], 'subject': X.maths4, 'mark': i == 3 ? 7000 : [7500, 5000, 9000][i], 'flags': 0, 'changed': 0, 'changes': 0, 'updated': 1});
    }
    db.touch({'exams', 'exam_rules', 'exam_marks'});
    m = blendMarks(db, sources);
    // K4's End is now 7000 and carries 50%: 7000, scaled; the others as they were
    expect([for (var i = 0; i < 4; i++) m[k(i)]!.worked], [7450, 5300, 8625, 7000]);
    expect(m[k(3)]!.parts.last.via, hexOf(supp), reason: 'the parts say a mark came from the second chance');
    expect(finalMarks(db, hexOf(end)).via, hexOf(supp));
    // the exam and its second chance together would count the exam twice; a mark counted by way of another is a warning, and is allowed once agreed
    expect(twiceWarning(db, [hexOf(end), hexOf(supp)]), contains('End and Retake would be counted twice'));
    expect(twiceWarning(db, [hexOf(opener), hexOf(mid), hexOf(end)]), isNull);
    // a circle: the second chance cannot be a source of the exam it is a second chance for
    expect(sourceProblem(db, exam: hexOf(end), term: hex(X.term), sources: [hexOf(supp), hexOf(mid)]), contains('circle'));
    expect(sourceProblem(db, term: hex(X.term), sources: [hexOf(opener), hexOf(mid)]), isNull);
    // another year
    final other = _id(), t28 = _id();
    insertRow(db, 'terms', {'id': t28, 'year': DateTime.now().year + 1, 'number': 1, 'name': 'Term 1 next year', 'starts': 1, 'ends': 2, 'created': 1});
    insertRow(db, 'exams', {'id': other, 'name': 'Next year', 'term': t28, 'starts': 1, 'ends': 2, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 2});
    expect(sourceProblem(db, term: hex(X.term), sources: [hexOf(opener), hexOf(other)]), 'Next year is of another year.');
    db.touch({'terms'});
  });

  test('a source counted twice by way of a consolidated exam, and a circle through one', () async {
    final (s, who) = await examSchool();
    final db = s.db;
    final a = writtenExam(db, 'A', {0: {'maths': 8000}}, who), b = writtenExam(db, 'B', {0: {'maths': 6000}}, who), c = writtenExam(db, 'C', {0: {'maths': 7000}}, who);
    final cons = _id(), top = _id();
    for (final (id, name, srcs) in [(cons, 'Combined', [a, b]), (top, 'Top', [cons, c])]) {
      insertRow(db, 'exams', {'id': id, 'name': name, 'term': X.term, 'starts': 1, 'ends': 2, 'status': 3, 'staff': X.office, 'created': 1, 'updated': 1, 'kind': 1, 'type': 2});
      insertRow(db, 'exam_rules', {'exam': id, 'type': 2, 'missing': 1, 'least': 50, 'staff': X.office, 'created': 1, 'updated': 1});
      for (final (i, x) in srcs.indexed) {
        insertRow(db, 'exam_sources', {'exam': id, 'source': x, 'weight': 5000, 'position': i});
      }
    }
    db.touch({'exams', 'exam_rules', 'exam_sources'});
    expect(twiceWarning(db, [hexOf(cons), hexOf(a)]), contains('A would be counted twice'));
    expect(twiceWarning(db, [hexOf(top), hexOf(b)]), contains('B would be counted twice'));
    expect(twiceWarning(db, [hexOf(cons), hexOf(c)]), isNull);
    expect(sourceProblem(db, exam: hexOf(cons), term: hex(X.term), sources: [hexOf(top), hexOf(c)]), contains('circle'));
    expect(sourceProblem(db, exam: hexOf(top), term: hex(X.term), sources: [hexOf(cons), hexOf(c)]), isNull);
    // what the exams offered as sources leave out: the exam itself and what is built on it
    final choices = sourceChoices(db, term: hex(X.term), exam: hexOf(cons));
    expect(choices.map((c) => c.name).toSet(), {'A', 'B', 'C'});
    // what depends on an exam, however far, and what a person is told
    expect(dependentsOf(db, hexOf(a)).map((d) => d.name), ['Combined']);
    expect(allDependentsOf(db, hexOf(a)).map((d) => d.name).toSet(), {'Combined', 'Top'});
    expect(dependentsWords(db, hexOf(a)), allOf(contains('Combined'), contains('Top'), contains('follows this change')));
    expect(dependentsWords(db, hexOf(top)), isNull);
    db.execute('UPDATE exams SET status = 4 WHERE id = ?', [top]);
    expect(dependentsWords(db, hexOf(a)), allOf(contains('Top (consolidated exam, published)'), contains('stays as it is until you work it out again')));
  });

  test('a year average begins with the consolidated exam of each term, else the last exam of it', () async {
    final (s, who) = await examSchool();
    final db = s.db;
    final t2 = _id();
    insertRow(db, 'terms', {'id': t2, 'year': DateTime.now().year, 'number': 2, 'name': 'Term 2', 'starts': 1, 'ends': 2, 'created': 1});
    db.touch({'terms'});
    final o = writtenExam(db, 'Opener', {0: {'maths': 8000}}, who), e1 = writtenExam(db, 'End 1', {0: {'maths': 7000}}, who);
    final c1 = writtenExam(db, 'Term 1 result', {0: {'maths': 7500}}, who, type: 2);
    final e2 = writtenExam(db, 'End 2', {0: {'maths': 7000}}, who, term: t2);
    expect(defaultYearSources(db, term: hex(t2)), [hexOf(c1), hexOf(e2)]);
    expect(hexOf(o).isNotEmpty && hexOf(e1).isNotEmpty, isTrue);
  });

  test('the students a supplementary exam proposes: absent, or below the mark the school sets, only those who take the subject', () async {
    final (s, who) = await examSchool();
    final db = s.db;
    final end = writtenExam(db, 'End', {0: {'maths': 7500}, 1: {'maths': 5000}, 2: {'maths': 4999}, 3: {'maths': 2500}}, who);
    // K5 was absent in Maths; K1 took Art (a subject he takes) and was absent in it; K6 was absent in Art but does not take it
    final pm = _id(), pa = _id();
    insertRow(db, 'papers', {'id': pm, 'exam': end, 'grade': X.form4, 'subject': X.maths4, 'marks': 100});
    insertRow(db, 'papers', {'id': pa, 'exam': end, 'grade': X.form4, 'subject': X.art4, 'marks': 50});
    insertRow(db, 'exam_entries', {'student': who['Blue']![4], 'paper': pm, 'absent': 1, 'staff': X.office, 'at': 1, 'changes': 1});
    insertRow(db, 'exam_entries', {'student': who['Blue']![0], 'paper': pa, 'absent': 1, 'staff': X.office, 'at': 1, 'changes': 1});
    insertRow(db, 'exam_entries', {'student': who['Blue']![5], 'paper': pa, 'absent': 1, 'staff': X.office, 'at': 1, 'changes': 1});
    db.touch({'papers', 'exam_entries'});
    String name(Taker t) => '${db.value('SELECT name FROM students WHERE id = ?', [bytesOf(t.student)])}|${db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(t.subject)])}|${t.why}';
    var list = proposeTakers(db, hexOf(end), below: 5000).map(name).toSet();
    expect(list, {'Blue Kid 5|Mathematics|1', 'Blue Kid 1|Art|1', 'Blue Kid 3|Mathematics|2', 'Blue Kid 4|Mathematics|2'});
    // a lower mark proposes fewer
    list = proposeTakers(db, hexOf(end), below: 3000).map(name).toSet();
    expect(list, {'Blue Kid 5|Mathematics|1', 'Blue Kid 1|Art|1', 'Blue Kid 4|Mathematics|2'});
  });

  test('a finished exam proposes the students who took the subject and have no mark', () async {
    final (s, who) = await examSchool();
    final db = s.db;
    final end = writtenExam(db, 'End', {0: {'maths': 7500}, 1: {'maths': 6000}}, who, status: 4);
    insertRow(db, 'papers', {'id': _id(), 'exam': end, 'grade': X.form4, 'subject': X.maths4, 'marks': 100});
    db.touch({'papers'});
    final got = proposeTakers(db, hexOf(end), below: 1000).where((t) => t.subject == hexOf(X.maths4));
    // every other student of Form 4 (Blue 3 to 6 and the six of Green) has no mark in a subject they take
    expect(got.length, 10);
    expect(got.every((t) => t.why == whyAbsent), isTrue);
  });
}

String hex(Uint8List b) => hexOf(b);
