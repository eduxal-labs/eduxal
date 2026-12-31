// The exam timetable as the device has it: sittings (a paper on a date at a time) and duties (a class in a sitting: its invigilator and room), read from
// the school's rows, with the names the views and the lists need.

import '../data/db.dart';
import '../data/ids.dart';
import 'exam_data.dart';

class Sitting {
  const Sitting({required this.id, required this.paper, required this.date, required this.starts, required this.ends, required this.fixed});
  final String id;
  final XmPaper paper;
  final int date;
  final int starts;
  final int ends;
  final bool fixed;
}

class Duty {
  const Duty({required this.sitting, required this.stream, required this.streamName, required this.grade, this.staff, this.staffName, this.room});
  final String sitting;
  final String stream;
  final String streamName;
  final String grade;
  final String? staff;
  final String? staffName;
  final String? room;
}

class ExamTt {
  ExamTt(this.exam, this.sittings, this.duties);
  final String exam;
  final List<Sitting> sittings;
  final List<Duty> duties;

  bool get isEmpty => sittings.isEmpty;
  Sitting? sitting(String id) => sittings.where((s) => s.id == id).firstOrNull;
  List<Duty> dutiesOf(String sitting) => [for (final d in duties) if (d.sitting == sitting) d];

  /// Dates in order.
  List<int> get dates => ({for (final s in sittings) s.date}.toList()..sort());

  List<Sitting> onDate(int date) => [for (final s in sittings) if (s.date == date) s]..sort((a, b) => a.starts != b.starts ? a.starts.compareTo(b.starts) : a.paper.title.compareTo(b.paper.title));

  /// What a class sits, in time order: the sittings of papers whose class list has it.
  List<(Sitting, Duty)> ofClass(String stream) => [
    for (final d in duties)
      if (d.stream == stream) (sitting(d.sitting)!, d),
  ]..sort((a, b) => a.$1.date != b.$1.date ? a.$1.date.compareTo(b.$1.date) : a.$1.starts.compareTo(b.$1.starts));

  List<(Sitting, Duty)> ofGrade(String grade) => [for (final s in sittings) if (s.paper.grade == grade) for (final d in dutiesOf(s.id).take(1)) (s, d)]..sort((a, b) => a.$1.date != b.$1.date ? a.$1.date.compareTo(b.$1.date) : a.$1.starts.compareTo(b.$1.starts));

  List<(Sitting, Duty)> ofStaff(String staff) => [
    for (final d in duties)
      if (d.staff == staff) (sitting(d.sitting)!, d),
  ]..sort((a, b) => a.$1.date != b.$1.date ? a.$1.date.compareTo(b.$1.date) : a.$1.starts.compareTo(b.$1.starts));

  /// Everyone with a duty, by name.
  List<(String, String)> get invigilators {
    final seen = <String, String>{};
    for (final d in duties) {
      if (d.staff != null) seen[d.staff!] = d.staffName ?? 'Staff';
    }
    return seen.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => a.$2.compareTo(b.$2));
  }
}

ExamTt loadExamTt(Db db, String exam) {
  final papers = {for (final p in examPapers(db, exam)) p.id: p};
  final sits = <Sitting>[];
  for (final r in db.select('SELECT id, paper, day, starts, ends, fixed FROM exam_sittings WHERE exam = ?', [bytesOf(exam)])) {
    final p = papers[hexOf(r['paper'])];
    if (p == null) continue;
    sits.add(Sitting(id: hexOf(r['id']), paper: p, date: (r['day'] as int?) ?? 0, starts: (r['starts'] as int?) ?? 0, ends: (r['ends'] as int?) ?? 0, fixed: r['fixed'] == 1 || r['fixed'] == true));
  }
  final ids = {for (final s in sits) s.id};
  final names = {for (final u in db.select('SELECT id, name FROM users')) hexOf(u['id']): (u['name'] as String?) ?? ''};
  final streams = {for (final r in db.select('SELECT s.id, s.name, s.grade FROM streams s')) hexOf(r['id']): (r['name'] as String? ?? '', hexOf(r['grade']))};
  final duties = <Duty>[];
  for (final r in db.select('SELECT sitting, stream, invigilator, room FROM exam_duties')) {
    final sid = hexOf(r['sitting']);
    if (!ids.contains(sid)) continue;
    final st = hexOf(r['stream']);
    final grade = streams[st]?.$2 ?? '';
    final gname = db.value('SELECT name FROM grades WHERE id = ?', [bytesOf(grade)]) as String?;
    final digits = RegExp(r'\d+').firstMatch(gname ?? '')?.group(0);
    duties.add(
      Duty(
        sitting: sid,
        stream: st,
        streamName: '${digits ?? gname ?? ''} ${streams[st]?.$1 ?? ''}'.trim(),
        grade: grade,
        staff: r['invigilator'] == null ? null : hexOf(r['invigilator']),
        staffName: r['invigilator'] == null ? null : names[hexOf(r['invigilator'])],
        room: r['room'] as String?,
      ),
    );
  }
  duties.sort((a, b) => a.streamName.compareTo(b.streamName));
  return ExamTt(exam, sits, duties);
}
