// Who sees what: the school's own rights, read as they are today.
import 'package:eduxal_school/analytics/insights.dart';
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/rights.dart';
import 'package:eduxal_school/analytics/series.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/exam_school.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const spec = Spec(classes: 3, perClass: 14, subjects: 4, exams: 3);

  Future<(Reach, dynamic, dynamic)> reachFor(String role, {String id = 'f1'}) async {
    final s = await examSchool(spec, role: role, id: id);
    final ds = loadDataset(s.ctx.db);
    return (reachOf(s.ctx.access, ds), s, ds);
  }

  test('the owner sees everything', () async {
    final (r, _, ds) = await reachFor('owner', id: 'a1');
    expect(r.everything, isTrue);
    expect(r.seesGrade(ds.grades.first.id), isTrue);
    expect(r.seesSchool(ds), isTrue);
  });

  test('the head, with the right over the whole school, sees every class whole and may compare teachers', () async {
    final (r, _, ds) = await reachFor('head', id: 'a2');
    expect(r.everything, isFalse);
    expect(r.wholeClasses.length, 3);
    expect(r.seesGrade(ds.grades.first.id), isTrue);
    expect(r.mayJudgeTeachers(ds.grades.first.id), isTrue);
    expect(r.seesSchool(ds), isTrue);
    expect(r.family, isFalse);
  });

  test('a class teacher sees their class whole and nothing of the others', () async {
    final (r, s, ds) = await reachFor('classTeacher', id: 'a3');
    final mine = hexOf(s.data.classes.first);
    expect(r.wholeClasses, {mine});
    expect(r.seesClass(mine), isTrue);
    expect(r.seesClass(hexOf(s.data.classes[1])), isFalse);
    expect(r.seesGrade(ds.grades.first.id), isFalse);
    expect(r.mayJudgeTeachers(ds.grades.first.id), isFalse);
    expect(r.seesSchool(ds), isFalse);
  });

  test('a teacher sees only the subjects they teach, in the classes they teach them in', () async {
    final (r, s, ds) = await reachFor('teacher', id: 'a4');
    final c0 = hexOf(s.data.classes[0]), c1 = hexOf(s.data.classes[1]), c2 = hexOf(s.data.classes[2]);
    final subs = s.data.subjectsOf[s.data.grades.first] as List;
    expect(r.wholeClasses, isEmpty);
    expect(r.seesClass(c0), isFalse);
    expect(r.seesSubject(c0, hexOf(subs[0])), isTrue);
    expect(r.seesSubject(c0, hexOf(subs[1])), isFalse);
    expect(r.seesSubject(c1, hexOf(subs[1])), isTrue);
    expect(r.seesSubject(c1, hexOf(subs[0])), isFalse);
    expect(r.touchesClass(c2), isFalse);
    expect(r.staff, isTrue);
    expect(r.mayJudgeTeachers(ds.grades.first.id), isFalse);
  });

  test('a guardian sees their own child only, as a family', () async {
    final (r, s, ds) = await reachFor('guardian', id: 'a5');
    expect(r.staff, isFalse);
    expect(r.family, isTrue);
    expect(r.children, [hexOf(s.data.students.first)]);
    expect(r.wholeClasses, isEmpty);
    expect(r.seesClass(hexOf(s.data.classes.first)), isFalse);
    expect(r.any, isTrue);
    expect(ds.students.length, 42);
  });

  test('someone with no right sees nothing', () async {
    final (r, _, _) = await reachFor('nobody', id: 'a6');
    expect(r.any, isFalse);
  });

  test('sentences are written only about what the person may see', () async {
    final s = await examSchool(spec, role: 'owner', id: 'a7');
    final lens = Analytics.of(s.ctx.db).lens;
    final ds = lens.ds;
    final grade = ds.grades.first.id;
    final exam = ds.examsInOrder.last.id;
    final full = gradeInsights(lens, exam, grade, reach: Reach(everything: true), limit: 40);
    expect(full, isNotEmpty);
    for (final i in full) {
      expect(i.text, isNotEmpty);
      expect(i.proof, isNotEmpty, reason: i.id);
      expect(i.proof.every((f) => f.basis.isNotEmpty), isTrue, reason: i.id);
    }
    // a person who sees nothing is told nothing
    expect(gradeInsights(lens, exam, grade, reach: Reach(), limit: 40), isEmpty);
    // a class teacher of one class gets nothing that names another class
    final first = ds.classes.first, other = ds.classes[1];
    final mine = gradeInsights(lens, exam, grade, reach: Reach(wholeClasses: {first.id}), limit: 40);
    for (final i in mine) {
      expect(i.text.contains(other.name), isFalse, reason: i.text);
      expect(i.cls == null || i.cls == first.id, isTrue, reason: i.id);
    }
  });
}
