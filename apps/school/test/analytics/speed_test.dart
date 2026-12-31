// A large school (1,500 students, 12 subjects, 9 exams) must open in under a second on a common phone. A test machine is quicker than
// a phone, so the limit here is a third of it.
import 'package:eduxal_school/analytics/engine.dart';
import 'package:eduxal_school/analytics/load.dart';
import 'package:eduxal_school/analytics/series.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/exam_school.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a large school: load and work out every exam', () async {
    final s = await examSchool(large, id: 'ee');
    final db = s.ctx.db;
    expect(db.count('SELECT count(*) FROM students'), 1500);
    expect(db.count('SELECT count(*) FROM subjects WHERE grade = (SELECT id FROM grades LIMIT 1)'), 12);
    expect(db.count('SELECT count(*) FROM exams'), 9);
    final results = db.count('SELECT count(*) FROM results');
    // ignore: avoid_print
    print('results: $results');
    final a = Stopwatch()..start();
    final ds = loadDataset(db);
    final loaded = a.elapsedMilliseconds;
    // what opening one exam of one grade needs: the exam, the one before it, and last year's
    final lens = Lens(ds);
    final grade = ds.grades.first.id;
    final exam = ds.examsInOrder.last;
    final o = Stopwatch()..start();
    final g = lens.grade(exam.id, grade)!;
    final before = lens.before(exam.id, grade);
    lens.grade(before!.id, grade);
    final opened = o.elapsedMilliseconds;
    final b = Stopwatch()..start();
    var students = 0;
    for (final e in ds.examsInOrder) {
      final r = computeExam(ds, e.id);
      students += r.grades.values.fold<int>(0, (n, g) => n + g.students.length);
    }
    final worked = b.elapsedMilliseconds;
    // ignore: avoid_print
    print('load ${loaded}ms, one grade of one exam with the one before ${opened}ms, all nine exams of all grades ${worked}ms');
    expect(g.students.length, 300);
    expect(students, 1500 * 9);
    expect(loaded + opened, lessThan(400));
    // every exam of every grade at once (a comparison of the whole school) reads the marks of nine exams
    expect(worked, lessThan(1800));
    s.ctx.db.close();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
