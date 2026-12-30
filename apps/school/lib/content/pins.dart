// A student's own paper, as the school keeps it. The questions are chosen on a device (compose.dart) and, once chosen, pinned in the
// school's `picks` (one row per student and piece of work: [[question, version, lesson], ...] in paper order, the first write standing), so
// that what a teacher is shown, what is printed again and what is marked are the same questions however the bank or the student's mastery
// changes. Papers printed before pins existed have none: the first pin is a new choice, and marking follows the codes printed on the paper.

import 'dart:convert';

import '../data/takes.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/classes_data.dart' show workById;
import '../ui/scope.dart';
import 'compose.dart';
import 'paper_pdf.dart';
import 'store.dart';
import 'unreviewed.dart';

/// What a piece of work's papers are made from.
class WorkSpec {
  WorkSpec({required this.item, required this.title, required this.homework, required this.subject, required this.subjectName, required this.stream, required this.streamName, required this.topics, this.lesson, required this.marks, this.due, this.minutes, this.shared = false, this.list});
  final String item;
  final String title;
  final bool homework;
  final String subject;
  final String subjectName;
  final String stream;
  final String streamName;
  final List<String> topics;
  final String? lesson;
  final int marks;
  final int? due;

  /// How long the paper is given, printed at its top; none = no time limit.
  final int? minutes;

  /// The same questions for every student, and the one list they all have (JSON, as in `picks`).
  final bool shared;
  final String? list;
}

/// The work as its class sees it, or null when this user does not teach it (or it is not on this device).
WorkSpec? workSpec(SchoolCtx s, String item) {
  final w = workById(s.db, s.access, item);
  if (w == null) return null;
  final subject = s.db.value('SELECT subject FROM allocations WHERE id = ?', [bytesOf(w.allocation)]);
  if (subject == null) return null;
  final topics = <String>[];
  String? lesson;
  String topicOfLesson(Object? id) => hexOf(s.db.value('SELECT topic FROM lessons WHERE id = ?', [id]));
  if (w.homework) {
    for (final c in s.db.select('SELECT item, kind FROM coverage WHERE homework = ?', [bytesOf(item)])) {
      final t = c['kind'] == 1 ? topicOfLesson(c['item']) : hexOf(c['item']);
      if (t.isNotEmpty && !topics.contains(t)) topics.add(t);
    }
  } else {
    final a = s.db.first('SELECT item, kind FROM assessments WHERE id = ?', [bytesOf(item)]);
    if (a == null) return null;
    if (a['kind'] == 1) {
      lesson = hexOf(a['item']);
      topics.add(topicOfLesson(a['item']));
    } else {
      topics.add(hexOf(a['item']));
    }
  }
  if (topics.isEmpty || topics.any((t) => t.isEmpty)) return null;
  return WorkSpec(item: item, title: w.title, homework: w.homework, subject: hexOf(subject), subjectName: w.subjectName, stream: w.stream, streamName: w.streamName, topics: topics, lesson: lesson, marks: w.marks, due: w.due, minutes: w.minutes, shared: w.shared, list: w.list);
}

/// The students placed in a class now, by name; with a piece of work, those who take its subject and those who have something of it already.
/// [kept] false: only those who take the subject (who a piece of work waits for), not also those who stopped but have something of it.
List<Pick> classPicks(Db db, String stream, String streamName, {String? item, bool kept = true}) {
  final takes = item == null ? null : (kept ? workStudentsOf(db, item) : takersOfWork(db, item));
  return [
  for (final r in db.select('SELECT st.id, st.name, st.number FROM placements p JOIN students st ON st.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY st.name', [bytesOf(stream)]))
    if (takes == null || takes(hexOf(r['id']))) Pick(hexOf(r['id']), (r['name'] as String?) ?? '', '${r['number'] ?? ''}', streamName),
  ];
}

/// The pinned questions of every student of a piece of work.
Map<String, List<Pinned>> pinsOf(Db db, String item) => {
  for (final r in db.select('SELECT student, list FROM picks WHERE item = ?', [bytesOf(item)])) hexOf(r['student']): parsePins(r['list'] as String? ?? '[]'),
};

/// The questions of these students: their own pins, and for work that is the same for everyone the one list for any who have none yet
/// (a student who joined after the questions were accepted).
Map<String, List<Pinned>> pinsFor(Db db, WorkSpec w, Iterable<String> students) {
  final out = pinsOf(db, w.item);
  final list = w.shared ? w.list : null;
  if (list != null) {
    for (final st in students) {
      out.putIfAbsent(st, () => parsePins(list));
    }
  }
  return out;
}

List<Pinned> parsePins(String json) => [
  for (final q in (jsonDecode(json) as List).cast<List>()) (question: '${q[0]}', version: '${q[1]}', lesson: q.length > 2 ? q[2] as String? : null),
];

String pinsJson(StudentPaper p) => jsonEncode([for (final q in p.questions) [q.id, q.version, q.lesson]]);

/// Keep the choice of these papers, for those that have none yet. Not for a paper that had to leave a question out, and only for people who may.
void pinPapers(SchoolCtx s, String item, String stream, Iterable<StudentPaper> papers) {
  // The school decides who may; this only spares an action that is sure to be refused.
  final w = workById(s.db, s.access, item);
  if (w == null || w.shared || !s.access.can('results', 'pin', w.chain)) return;
  final have = pinsOf(s.db, item);
  final fresh = [for (final p in papers) if (!have.containsKey(p.student) && p.questions.isNotEmpty) p];
  if (fresh.isEmpty) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act(
    'results',
    'pin',
    ResultsPin(item: bytesOf(item), picks: [for (final p in fresh) ResultsPin_PicksItem(student: bytesOf(p.student), list: pinsJson(p))]),
    what: 'Kept the questions of ${fresh.length == 1 ? 'a paper' : '${fresh.length} papers'}',
    local: (l) {
      for (final p in fresh) {
        l.put('picks', {'student': bytesOf(p.student), 'item': bytesOf(item), 'list': pinsJson(p), 'created': now});
      }
    },
  );
}

/// The papers of a piece of work for these students (all of the class when [only] is null): pinned ones as they were, new ones chosen
/// now and pinned. Throws [ContentMissing] when a question is not on this device and cannot be fetched.
Future<List<StudentPaper>> papersFor(SchoolCtx s, WorkSpec w, {Set<String>? only, bool gaps = true, bool unreviewed = false, bool strict = true}) async {
  // The whole class means those who take the subject; a student who stopped but has a paper is printed when chosen.
  final all = classPicks(s.db, w.stream, w.streamName, item: w.item, kept: only != null);
  final students = [for (final p in all) if (only == null || only.contains(p.student)) p];
  final incomplete = <String>{};
  final papers = await composePapers(
    db: s.db,
    store: contentStoreFor(s.id),
    item: w.item,
    subject: w.subject,
    topics: w.topics,
    lesson: w.lesson,
    students: students,
    marks: w.marks,
    gaps: gaps,
    unreviewed: unreviewed ? (topic) => unreviewedOf(s, topic) : null,
    pins: pinsFor(s.db, w, [for (final p in students) p.student]),
    incomplete: incomplete,
    strict: strict,
  );
  pinPapers(s, w.item, w.stream, [for (final p in papers) if (!incomplete.contains(p.student)) p]);
  return papers;
}

/// What to say when a student's questions cannot be shown.
const notOnDevice = 'These questions are not on this device yet. Connect to the internet once and open this again.';
