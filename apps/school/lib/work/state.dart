// What a piece of work looks like to the person who opens it: where it is (its status, always worked out, never set by hand), a small
// progress strip, and for each student of the class their score, how much of their paper is scanned and whether they were there.
// Everything is read from the rows on this device, so it works offline; the scans still on this device (not uploaded yet) come in from the queue.

import '../content/paper_state.dart';
import '../content/pins.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../screens/classes_data.dart';
import '../screens/office_a_common.dart' show waitingIds;

/// Where a piece of work is. Worked out from the rows, in this order.
enum WorkStatus {
  draft('Draft'),
  ready('Ready'),
  scanning('Scanning'),
  marking('Marking'),
  toReview('To review'),
  done('Done'),
  released('Released');

  const WorkStatus(this.label);
  final String label;
}

/// The scan mark of a student: green check (all pages), amber "n of m" (some), grey (none yet), red (a page needs a person), a small
/// spinner (being uploaded or read), or absent.
enum ScanMark { none, partial, complete, problem, busy, absent }

/// One student of the class, as the work page shows them.
class StudentRow {
  StudentRow({
    required this.id,
    required this.name,
    required this.number,
    this.photo,
    this.score,
    required this.marks,
    required this.mark,
    this.have = 0,
    this.of = 0,
    this.missing = const [],
    this.unsure = 0,
    this.absent = false,
    this.released = false,
    this.waiting = false,
    this.hasPaper = true,
    this.stopped = false,
    this.pages = const [],
    this.message,
  });
  final String id;
  final String name;
  final int number;
  final int? photo;

  /// The score, once there is one (marked, or entered by hand).
  final int? score;
  final int marks;
  final ScanMark mark;

  /// Pages scanned and how many the paper has (0 = not known yet); the pages that are not here; and the page numbers that are.
  final int have;
  final int of;
  final List<int> missing;
  final List<int> pages;

  /// Does not take the subject (any more) but has a paper, a page, a mark or an absence of this work, so is still here.
  final bool stopped;

  /// Is the work waiting for this student, or done with them? Not when absent; and someone who stopped the subject is not waited for, but what
  /// they handed in or were given a mark for counts.
  bool get counts => !absent && (!stopped || hasScore || mark == ScanMark.complete || mark == ScanMark.busy || mark == ScanMark.problem);

  /// What the paper still lacks, in plain words ("Page 2 of 3 is missing"), or null.
  final String? message;

  /// Answers the AI was unsure about.
  final int unsure;
  final bool absent;
  final bool released;

  /// A change of theirs is on this device and the school has not answered yet.
  final bool waiting;

  /// The student has questions (the work is accepted and they have a list).
  final bool hasPaper;

  bool get hasScore => score != null;
  bool get missingPages => of > 0 && missing.isNotEmpty;

  /// "12/20", or nothing.
  String? get scoreWords => score == null ? null : '$score/$marks';

  /// The scan mark's words: "3 of 4" (the page count is known), "3 pages", "Absent" and so on.
  String get markWords => switch (mark) {
    ScanMark.none => 'Not scanned',
    ScanMark.partial => of > 0 ? '$have of $of' : '$have ${have == 1 ? 'page' : 'pages'}',
    ScanMark.complete => 'All pages',
    ScanMark.problem => 'Needs you',
    ScanMark.busy => 'Reading',
    ScanMark.absent => 'Absent',
  };
}

/// What a filter of the students means.
abstract final class Show {
  static const notScanned = 'none';
  static const missing = 'missing';
  static const review = 'review';
  static const absent = 'absent';
  static const done = 'done';

  static bool matches(String? how, StudentRow r) => switch (how) {
    notScanned => r.mark == ScanMark.none && r.counts && !r.hasScore,
    missing => r.mark == ScanMark.partial || r.missingPages,
    review => r.unsure > 0 || r.mark == ScanMark.problem,
    absent => r.absent,
    done => r.hasScore && r.unsure == 0 && r.mark != ScanMark.problem,
    _ => true,
  };
}

class WorkProgress {
  const WorkProgress({required this.present, required this.scanned, required this.marked, required this.toReview, this.average});

  /// Students who sat it (not absent, and not those who stopped the subject without handing anything in).
  final int present;
  final int scanned;
  final int marked;
  final int toReview;
  final double? average;
}

class WorkState {
  WorkState({required this.work, required this.rows, required this.status, required this.progress, required this.toSort, required this.waitingUploads});
  final Work work;
  final List<StudentRow> rows;
  final WorkStatus status;
  final WorkProgress progress;

  /// Pages at the school that need a person (not readable, whose is it, from an old paper ...).
  final List<Rec> toSort;

  /// Scans on this device the school does not have yet.
  final int waitingUploads;
}

/// The marks of a paper that is made for nobody in particular are out of the work's marks.
WorkState workState(Db db, Work w, {int waitingUploads = 0, int failedUploads = 0}) {
  final item = bytesOf(w.id);
  // Those who take the subject (a joint subject's member), and whoever has a paper, a page, a mark or an absence of it, though they stopped taking it.
  final stoppedBy = takersOfWork(db, w.id);
  final takes = withKept(db, w.id, stoppedBy);
  final present = [
    for (final r in db.select('SELECT st.id, st.name, st.number, st.photo FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name', [bytesOf(w.stream)]))
      if (takes == null || takes(hexOf(r['id']))) r,
  ];
  final results = {for (final r in db.select('SELECT student, score, status, released FROM results WHERE item = ?', [item])) hexOf(r['student']): r};
  final unsure = {for (final r in db.select('SELECT student, count(*) AS n FROM answers WHERE item = ? AND unsure IS NOT NULL GROUP BY student', [item])) hexOf(r['student']): r['n'] as int};
  final sheets = <String, List<Map<String, Object?>>>{};
  final toSort = <Rec>[];
  for (final r in db.select('SELECT h.*, st.name FROM sheets h LEFT JOIN students st ON st.id = h.student WHERE h.item = ? ORDER BY h.page, h.created', [item])) {
    final student = r['student'];
    if (student != null) (sheets[hexOf(student)] ??= []).add({...r});
    if (r['status'] == 3) toSort.add(r);
  }
  final picks = {for (final r in db.select('SELECT student, pages FROM picks WHERE item = ?', [item])) hexOf(r['student']): r['pages'] as int?};
  final pins = pinsOf(db, w.id);
  final absences = {for (final r in db.select('SELECT student FROM absences WHERE item = ?', [item])) hexOf(r['student'])};
  final waiting = waitingIds(db, 'results');
  final rows = <StudentRow>[];
  for (final p in present) {
    final id = hexOf(p['id']);
    final mine = sheets[id] ?? const [];
    final res = results[id];
    final scored = res != null && (res['status'] as int? ?? 0) > 0;
    final told = mine.where((h) => h['pages'] != null).map((h) => h['pages'] as int).fold(0, (a, b) => a > b ? a : b);
    final of = told > 0 ? told : (picks[id] ?? (w.shared ? w.pages : null) ?? 0);
    final state = paperState([for (final h in mine) h], pin: pins[id]);
    final have = {for (final h in mine) if (h['status'] != 0 && h['cuts'] != null && h['page'] != null) h['page'] as int}.length;
    // A page scanned means the student was there, whatever an absence says.
    final isAbsent = absences.contains(id) && mine.isEmpty && !scored;
    final missing = of > 0 ? [for (var n = 1; n <= of; n++) if (!{for (final h in mine) if (h['status'] != 0 && h['cuts'] != null && h['page'] != null) h['page'] as int}.contains(n)) n] : <int>[];
    final mark = isAbsent
        ? ScanMark.absent
        : mine.any((h) => h['status'] == 3)
        ? ScanMark.problem
        : mine.any((h) => h['status'] == 0)
        ? ScanMark.busy
        : mine.isEmpty
        ? (scored ? ScanMark.complete : ScanMark.none)
        : (of > 0 ? (missing.isEmpty ? ScanMark.complete : ScanMark.partial) : (state.complete ? ScanMark.complete : ScanMark.partial));
    rows.add(StudentRow(
      id: id,
      name: (p['name'] as String?) ?? '',
      number: (p['number'] as int?) ?? 0,
      photo: p['photo'] as int?,
      score: scored ? res['score'] as int? : null,
      marks: w.marks,
      mark: mark,
      have: have,
      of: of,
      missing: mine.isEmpty ? const [] : missing,
      pages: [for (final h in mine) if (h['page'] != null) h['page'] as int],
      message: mine.isEmpty || mark == ScanMark.problem ? null : (state.message ?? (missing.isNotEmpty && have > 0 ? (missing.length == 1 ? 'Page ${missing.first} of $of is missing' : null) : null)),
      unsure: unsure[id] ?? 0,
      absent: isAbsent,
      released: res?['released'] != null,
      waiting: waiting.contains(id),
      hasPaper: w.shared ? (w.list != null) : pins.containsKey(id),
      stopped: stoppedBy != null && !stoppedBy(id),
    ));
  }
  final here = rows.where((r) => r.counts).toList();
  final marked = here.where((r) => r.hasScore).length;
  final scores = [for (final r in here) if (r.hasScore) r.score!];
  final progress = WorkProgress(
    present: here.length,
    scanned: here.where((r) => r.mark != ScanMark.none || r.hasScore).length,
    marked: marked,
    toReview: here.where((r) => r.unsure > 0 || r.mark == ScanMark.problem).length,
    average: scores.isEmpty ? null : scores.reduce((a, b) => a + b) / scores.length,
  );
  return WorkState(work: w, rows: rows, status: statusOf(w, here, toSort.isNotEmpty || failedUploads > 0, waitingUploads > 0), progress: progress, toSort: toSort, waitingUploads: waitingUploads);
}

/// The status, worked out: a draft until the questions are accepted; then Ready until a page or score comes; Scanning while papers are
/// still being scanned; Marking while complete papers are being marked; To review while a mark or a page needs the teacher; Done when
/// every student who sat it has a score; Released once the guardians have them all.
WorkStatus statusOf(Work w, List<StudentRow> here, bool pagesNeedYou, bool uploading) {
  if (w.draft) return WorkStatus.draft;
  final anyScore = here.any((r) => r.hasScore);
  final anyScan = here.any((r) => r.mark != ScanMark.none) || uploading;
  if (here.isNotEmpty && here.every((r) => r.hasScore && r.released)) return WorkStatus.released;
  if (here.any((r) => r.unsure > 0) || pagesNeedYou || here.any((r) => r.mark == ScanMark.problem)) return WorkStatus.toReview;
  if (here.isNotEmpty && here.every((r) => r.hasScore)) return WorkStatus.done;
  if (!anyScan && !anyScore) return WorkStatus.ready;
  // every paper is here (or has its score) and some are still being marked
  final waitingForMarks = here.where((r) => !r.hasScore).toList();
  if (waitingForMarks.isNotEmpty && waitingForMarks.every((r) => r.mark == ScanMark.complete || r.mark == ScanMark.busy) && !uploading) return WorkStatus.marking;
  return WorkStatus.scanning;
}

/// Who still lacks which page, in words: "Amina: page 2 of 3".
List<String> missingWords(List<StudentRow> rows) => [
  for (final r in rows)
    if (r.counts && r.mark == ScanMark.partial && r.missing.isNotEmpty) '${r.name}: ${r.missing.length == 1 ? 'page' : 'pages'} ${r.missing.join(', ')}${r.of > 0 ? ' of ${r.of}' : ''}',
];
