// Results from a spreadsheet: matched by admission number or name (or by order), the columns to papers, and a check of what would change before anything is saved.
import 'package:eduxal_school/exams/exam_data.dart';
import 'package:eduxal_school/exams/import_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const blue = 'blue';
  final students = [
    const ImpStudent('s1', 'John Kamau', 1001, blue, '4 Blue'),
    const ImpStudent('s2', 'Mary Wanjiru', 1002, blue, '4 Blue'),
    const ImpStudent('s3', 'Peter Otieno', 1003, blue, '4 Blue'),
    const ImpStudent('s4', 'Peter Otieno', 1004, 'green', '4 Green'),
  ];
  const maths = ImpPaper('m', 'Mathematics', 100, 'g', 'maths');
  const eng = ImpPaper('e', 'English', 60, 'g', 'eng');
  bool yes(ImpStudent s, ImpPaper p) => true;
  ImpResult run(List<List<String>> rows, IdBy by, {Map<String, Saved> saved = const {}, bool Function(ImpStudent, ImpPaper)? takes, bool Function(ImpStudent, ImpPaper)? may}) =>
      buildImport(rows: rows, idCol: 0, by: by, papers: {1: maths, 2: eng}, students: students, saved: saved, takes: takes ?? yes, may: may ?? yes, orderStudents: students.take(3).toList());

  test('by admission number, however it is written', () {
    final r = run([['1001', '55', '40'], ['ADM 1002', '60.0', 'abs'], ['9999', '1', '1']], IdBy.number);
    expect(r.found, 2);
    expect(r.rows.single.words, contains('9999'));
    final c = {for (final x in r.cells) '${x.student.id}${x.paper.id}': x};
    expect(c['s1m']!.edit.score, 55);
    expect(c['s2m']!.edit.score, 60);
    expect(c['s2e']!.edit.absent, isTrue);
    expect(r.problems, isEmpty);
  });

  test('by name in any order, and two with the same name are not guessed', () {
    final r = run([['Kamau John', '10', '10'], ['mary  wanjiru', '20', '20'], ['Peter Otieno', '1', '1']], IdBy.name);
    expect(r.found, 2);
    expect(r.rows.single.words, contains('2 students are called'));
    expect(r.good.map((c) => c.student.id).toSet(), {'s1', 's2'});
  });

  test('by order in a class', () {
    final r = run([['x', '10', '11'], ['y', '12', ''], ['z', '', '13'], ['w', '1', '1']], IdBy.order);
    expect(r.found, 3);
    expect(r.rows.single.words, contains('only 3 students'));
    expect(r.cells.length, 4);
  });

  test('what is wrong is said and left out; what is the same is not a change', () {
    final saved = {cellKey('s1', 'm'): const Saved(score: 55)};
    final r = run([['1001', '55', '70'], ['1002', 'abc', '-5'], ['1003', '101', 'a']], IdBy.number, saved: saved, takes: (s, p) => !(s.id == 's3' && p.id == 'e'), may: (s, p) => s.id != 's2' || p.id != 'e');
    String? why(String st, String p) => r.cells.where((c) => c.student.id == st && c.paper.id == p).firstOrNull?.problem;
    expect(why('s1', 'e'), '70 is more than 60');
    expect(why('s2', 'm'), '"abc" is not a mark');
    expect(why('s2', 'e'), '"-5" is below 0');
    expect(why('s3', 'm'), '101 is more than 100');
    expect(why('s3', 'e'), contains('does not take'));
    expect(r.cells.firstWhere((c) => c.student.id == 's1' && c.paper.id == 'm').changes, isFalse);
    expect(r.same, 1);
    expect(r.good, isEmpty);
    final may = run([['1002', '', '10']], IdBy.number, may: (s, p) => false);
    expect(may.problems.single.problem, contains('You may not'));
  });

  test('a student twice in the file', () {
    final r = run([['1001', '10', ''], ['1001', '20', '']], IdBy.number);
    expect(r.problems.single.problem, contains('twice'));
    expect(r.good.single.edit.score, 10);
  });

  test('the columns are guessed from the headings', () {
    final subjects = {'maths': 'Mathematics', 'sci': 'Science'};
    final papers = [maths, const ImpPaper('s1', 'Science · Paper 1', 60, 'g', 'sci'), const ImpPaper('s2', 'Science · Practical', 40, 'g', 'sci')];
    expect(guessPaper('Maths', papers, subjects)?.id, 'm');
    expect(guessPaper('MATHEMATICS %', papers, subjects)?.id, 'm');
    expect(guessPaper('Science Paper 1', papers, subjects)?.id, 's1');
    expect(guessPaper('Science Practical', papers, subjects)?.id, 's2');
    expect(guessPaper('Remarks', papers, subjects), isNull);
    final g = guessId(['Name', 'Adm No', 'Maths'], [['John Kamau', '1001', '50'], ['Mary Wanjiru', '1002', '60']], students);
    expect((g.idCol, g.by), (1, IdBy.number));
    final n = guessId(['Student', 'Maths'], [['John Kamau', '50'], ['Mary Wanjiru', '60']], students);
    expect((n.idCol, n.by), (0, IdBy.name));
  });
}
