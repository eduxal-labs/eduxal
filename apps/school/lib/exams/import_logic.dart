// Results pasted from a spreadsheet or read from a file, matched to students and papers, and checked: nothing is saved from here; the page shows what
// would change, and what is wrong, and only then are the results sent. Pure Dart so that it can be tested without the app.

import 'exam_data.dart';

/// How the rows are tied to students.
enum IdBy { number, name, order }

class ImpStudent {
  const ImpStudent(this.id, this.name, this.number, this.stream, this.streamName);
  final String id;
  final String name;
  final int number;
  final String stream;
  final String streamName;
}

class ImpPaper {
  const ImpPaper(this.id, this.title, this.marks, this.grade, this.subject);
  final String id;
  final String title;
  final int marks;
  final String grade;
  final String subject;
}

/// One cell the file would set.
class ImpCell {
  const ImpCell({required this.row, required this.student, required this.paper, required this.edit, required this.was, this.problem});
  final int row;
  final ImpStudent student;
  final ImpPaper paper;
  final CellEdit edit;
  final Saved? was;

  /// Why it cannot be saved (null: it can).
  final String? problem;
  bool get changes => problem == null && !(edit.score == was?.score && edit.absent == (was?.absent ?? false));
}

class ImpRowProblem {
  const ImpRowProblem(this.row, this.label, this.words);
  final int row;
  final String label;
  final String words;
}

class ImpResult {
  const ImpResult({required this.cells, required this.rows, required this.found, required this.problems});
  final List<ImpCell> cells;

  /// Rows that could not be matched to a student, or matched to two.
  final List<ImpRowProblem> rows;
  final int found;
  final List<ImpCell> problems;
  List<ImpCell> get good => [for (final c in cells) if (c.changes) c];
  int get same => cells.where((c) => c.problem == null && !c.changes).length;
}

String _squash(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
String _sorted(String s) => (_squash(s).split(' ')..sort()).join(' ');

/// A student by admission number: digits only, so "ADM 1042", "1042" and "1042.0" are one.
int? admissionOf(String v) {
  final m = RegExp(r'(\d+)(?:\.0+)?$').firstMatch(v.trim());
  return m == null ? null : int.tryParse(m[1]!);
}

/// What a cell of the file says: a mark, absent, or nothing (empty means leave it as it is). `problem` says why a value is not understood.
({CellEdit? edit, String? problem}) readValue(String text) {
  final t = text.trim().toLowerCase().replaceAll('%', '');
  if (t.isEmpty) return (edit: null, problem: null);
  if (t == 'a' || t == 'abs' || t == 'absent' || t == 'ab') return (edit: const CellEdit(absent: true), problem: null);
  if (t == '-' || t == '—' || t == 'x' || t == 'n/a' || t == 'na') return (edit: null, problem: null);
  final n = num.tryParse(t.replaceAll(',', '.'));
  if (n == null) return (edit: null, problem: '"$text" is not a mark');
  if (n < 0) return (edit: null, problem: '"$text" is below 0');
  if (n != n.roundToDouble()) return (edit: null, problem: '"$text" is not a whole mark');
  return (edit: CellEdit(score: n.toInt()), problem: null);
}

/// Match the rows to students and the columns to papers, and say what would change. [rows] have the identifying cell at [idCol]; [papers] maps a column
/// to its paper. For [IdBy.order] the rows are the students of [orderStudents] in order (the row's own cell is not used).
ImpResult buildImport({
  required List<List<String>> rows,
  required int idCol,
  required IdBy by,
  required Map<int, ImpPaper> papers,
  required List<ImpStudent> students,
  required Map<String, Saved> saved,
  required bool Function(ImpStudent, ImpPaper) takes,
  required bool Function(ImpStudent, ImpPaper) may,
  List<ImpStudent> orderStudents = const [],
}) {
  final byNumber = <int, List<ImpStudent>>{};
  final byName = <String, List<ImpStudent>>{};
  final byWords = <String, List<ImpStudent>>{};
  for (final s in students) {
    (byNumber[s.number] ??= []).add(s);
    (byName[_squash(s.name)] ??= []).add(s);
    (byWords[_sorted(s.name)] ??= []).add(s);
  }
  final cells = <ImpCell>[];
  final bad = <ImpRowProblem>[];
  final seen = <String, int>{};
  var found = 0;
  for (var r = 0; r < rows.length; r++) {
    final row = rows[r];
    final label = idCol >= 0 && idCol < row.length ? row[idCol] : '';
    ImpStudent? who;
    if (by == IdBy.order) {
      if (r >= orderStudents.length) {
        bad.add(ImpRowProblem(r, 'Row ${r + 1}', 'The class has only ${orderStudents.length} students.'));
        continue;
      }
      who = orderStudents[r];
    } else if (by == IdBy.number) {
      final n = admissionOf(label);
      final hit = n == null ? null : byNumber[n];
      if (hit == null || hit.isEmpty) {
        bad.add(ImpRowProblem(r, label.isEmpty ? 'Row ${r + 1}' : label, label.isEmpty ? 'No admission number.' : 'No student has the admission number $label.'));
        continue;
      }
      who = hit.first;
    } else {
      final key = _squash(label);
      final hit = byName[key] ?? byWords[_sorted(label)];
      if (key.isEmpty || hit == null || hit.isEmpty) {
        bad.add(ImpRowProblem(r, label.isEmpty ? 'Row ${r + 1}' : label, key.isEmpty ? 'No name.' : 'No student is called $label.'));
        continue;
      }
      if (hit.length > 1) {
        bad.add(ImpRowProblem(r, label, '${hit.length} students are called $label: use the admission number.'));
        continue;
      }
      who = hit.first;
    }
    found++;
    for (final e in papers.entries) {
      final text = e.key < row.length ? row[e.key] : '';
      final v = readValue(text);
      final p = e.value;
      if (v.edit == null && v.problem == null) continue;
      final was = saved[cellKey(who.id, p.id)];
      String? problem = v.problem;
      if (problem == null && v.edit!.score != null && v.edit!.score! > p.marks) problem = '${v.edit!.score} is more than ${p.marks}';
      if (problem == null && p.grade.isNotEmpty && !takes(who, p)) problem = '${who.name} does not take ${p.title}';
      if (problem == null && !may(who, p)) problem = 'You may not enter ${p.title} for ${who.streamName}';
      final key = cellKey(who.id, p.id);
      if (problem == null && seen.containsKey(key)) problem = 'This student is in the file twice (row ${seen[key]! + 1} and row ${r + 1})';
      seen[key] = r;
      cells.add(ImpCell(row: r, student: who, paper: p, edit: v.edit ?? const CellEdit(), was: was, problem: problem));
    }
  }
  return ImpResult(cells: cells, rows: bad, found: found, problems: [for (final c in cells) if (c.problem != null) c]);
}

/// Best guess of which column holds the admission number or the names, and which paper each other column is.
({int idCol, IdBy by}) guessId(List<String> headers, List<List<String>> rows, List<ImpStudent> students) {
  final numbers = {for (final s in students) s.number};
  final names = {for (final s in students) _sorted(s.name)};
  var best = (idCol: 0, by: IdBy.name, score: -1);
  for (var c = 0; c < headers.length; c++) {
    final col = [for (final r in rows) if (c < r.length && r[c].trim().isNotEmpty) r[c]];
    if (col.isEmpty) continue;
    final nHit = col.where((v) => numbers.contains(admissionOf(v))).length;
    final wHit = col.where((v) => names.contains(_sorted(v))).length;
    final h = _squash(headers[c]);
    final bonusN = RegExp(r'\b(adm|admission|number|no|reg)\b').hasMatch(h) ? 2 : 0;
    final bonusW = RegExp(r'\b(name|student|pupil|learner)\b').hasMatch(h) ? 2 : 0;
    if (nHit + bonusN * 3 >= best.score && nHit > 0) best = (idCol: c, by: IdBy.number, score: nHit + bonusN * 3);
    if (wHit + bonusW * 3 > best.score && wHit > 0) best = (idCol: c, by: IdBy.name, score: wHit + bonusW * 3);
  }
  return (idCol: best.idCol, by: best.by);
}

/// Which paper a column heading means: the subject's name (or a short form of it), with "1", "2", "paper 1" or "practical" picking among its papers.
ImpPaper? guessPaper(String header, List<ImpPaper> papers, Map<String, String> subjectNames) {
  final h = _squash(header);
  if (h.isEmpty) return null;
  ImpPaper? best;
  var bestScore = 0;
  for (final p in papers) {
    final subject = _squash(subjectNames[p.subject] ?? '');
    if (subject.isEmpty) continue;
    var score = 0;
    final words = subject.split(' ');
    if (h.contains(subject) || subject.contains(h) && h.length >= 3) {
      score = 10 + subject.length;
    } else if (h.length >= 3 && words.any((w) => w.length >= 3 && h.startsWith(w.substring(0, 3))) && (h.split(' ').first.length >= 3)) {
      score = 4;
    }
    if (score == 0) continue;
    final title = _squash(p.title);
    final rest = title.replaceFirst(subject, '').trim();
    if (rest.isNotEmpty && h.contains(rest)) score += 5;
    if (rest.isNotEmpty) {
      final digit = RegExp(r'\d').firstMatch(rest)?[0];
      if (digit != null && RegExp('(^|\\s)$digit\$|paper $digit|p$digit').hasMatch(h)) score += 4;
    }
    if (score > bestScore) {
      bestScore = score;
      best = p;
    }
  }
  return best;
}
