// What the Children section reads about one child, straight from the school's tables on this
// device: class, attendance (the school records only late and absent days), released results,
// published reports, fees, timetable, teachers and health. No network, no table of its own.

import 'dart:convert';

import 'package:intl/intl.dart';

import '../data/days.dart';
import '../data/grading.dart' show BandColours;
import '../data/db.dart';
import '../data/takes.dart';
import '../exams/types_data.dart' show markText;
import '../data/identifiers.dart';
import '../data/answers.dart';
import '../data/ids.dart';
import '../timetable/bell_store.dart' show scheduleOfLessons;
import '../ui/scope.dart';

const day = 86400000;

/// Tables the Children screens read, so they refresh when any of them change.
const kidTables = {
  'students',
  'transfers',
  'placements',
  'streams',
  'grades',
  'guardians',
  'attendance',
  'registers',
  'terms',
  'results',
  'assessments',
  'homeworks',
  'papers',
  'exams',
  'answers',
  'reports',
  'lines',
  'bands',
  'school_bands',
  'subjects',
  'invoices',
  'items',
  'fees',
  'choices',
  'structures',
  'settlements',
  'payments',
  'requests',
  'waivers',
  'slots',
  'periods',
  'timetables',
  'allocations',
  'users',
  'relations',
  'roles',
  'visits',
  'conditions',
  'incidents',
  'changes',
};

String firstOf(String n) => n.trim().split(' ').first;

/// One child as the guardian sees them.
class Kid {
  Kid(this.id, this.name, this.number, this.stream, this.grade, this.gradeName, this.streamName, this.curriculum, this.schedule, {this.official});
  final String id;
  final String name;
  final int number;
  final String? stream;
  final String? grade;
  final String gradeName;
  final String streamName;
  final String? curriculum;
  final String? schedule;

  /// The curriculum's own number when it asks for one and the school has it, e.g. ("Assessment number", "A1234").
  final (String, String)? official;

  String get first => firstOf(name);
  List<int> get bytes => bytesOf(id);

  /// "Grade 7 Blue".
  String get cls => [gradeName, streamName].where((x) => x.isNotEmpty).join(' ');
}

Kid? kidOf(Db db, String hex) {
  final r = db.first(
    '''
    SELECT s.id, s.name, s.number, st.id AS stream, st.name AS sname, st.schedule, g.id AS grade, g.name AS gname, g.curriculum
    FROM students s
    LEFT JOIN placements p ON p.student = s.id AND p."left" IS NULL
    LEFT JOIN streams st ON st.id = p.stream
    LEFT JOIN grades g ON g.id = st.grade
    WHERE s.id = ?''',
    [bytesOf(hex)],
  );
  if (r == null) return null;
  String? h(Object? v) => v == null ? null : hexOf(v);
  return Kid(
    hexOf(r['id']),
    (r['name'] as String?) ?? '',
    (r['number'] as int?) ?? 0,
    h(r['stream']),
    h(r['grade']),
    (r['gname'] as String?) ?? '',
    (r['sname'] as String?) ?? '',
    h(r['curriculum']),
    h(r['schedule']),
    official: _official(db, hexOf(r['id']), h(r['stream'])),
  );
}

(String, String)? _official(Db db, String student, String? stream) {
  final cn = numberForStream(db, stream);
  if (cn == null) return null;
  final v = db.value('SELECT value FROM identifiers WHERE student = ? AND scheme = ?', [bytesOf(student), cn.scheme]) as String?;
  return v == null ? null : (cn.label, v);
}

/// The user's children here, in name order.
List<Kid> kidsOf(Db db, SchoolCtx s) {
  final out = [for (final c in s.access.children) ?kidOf(db, c)];
  out.sort((a, b) => a.name.compareTo(b.name));
  return out;
}

// ---------- term ----------

class Term {
  Term(this.id, this.name, this.starts, this.ends);
  final String id;
  final String name;
  final int starts;
  final int ends;
}

Term? currentTerm(Db db) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final r =
      db.first('SELECT id, name, starts, ends FROM terms WHERE starts <= ? ORDER BY starts DESC LIMIT 1', [now]) ??
      db.first('SELECT id, name, starts, ends FROM terms ORDER BY starts LIMIT 1');
  if (r == null) return null;
  return Term(hexOf(r['id']), (r['name'] as String?) ?? '', (r['starts'] as int?) ?? 0, (r['ends'] as int?) ?? 0);
}

// ---------- attendance ----------

/// attendance.status: what the school recorded for a day (no row = present).
const absentWords = ['Absent', 'Late', 'Excused', 'Off sick', 'Left early'];
bool isAbsent(int status) => status == 0 || status == 2 || status == 3;

class Mark {
  Mark(this.day, this.status, this.reason);
  final int day;
  final int status;
  final String? reason;
}

class Attendance {
  Attendance(this.marks, this.days);
  final List<Mark> marks;

  /// School days so far this term (teaching days from the term start to today).
  final int days;

  int get absent => marks.where((m) => isAbsent(m.status)).length;
  int get late => marks.where((m) => m.status == 1).length;
  int get pct => days == 0 ? 100 : (((days - absent).clamp(0, days)) * 100 / days).round();
}

int todayUtc() {
  final x = DateTime.now();
  return DateTime.utc(x.year, x.month, x.day).millisecondsSinceEpoch;
}

int weekdaysBetween(int from, int to) {
  if (to < from) return 0;
  var d = DateTime.fromMillisecondsSinceEpoch(from, isUtc: true);
  d = DateTime.utc(d.year, d.month, d.day);
  final end = DateTime.fromMillisecondsSinceEpoch(to, isUtc: true);
  var n = 0;
  while (!d.isAfter(end)) {
    if (isSchoolDay(d)) n++;
    d = d.add(const Duration(days: 1));
  }
  return n;
}

Attendance attendanceOf(Db db, Kid k, Term? term) {
  final from = term?.starts ?? (todayUtc() - 90 * day);
  final marks = [
    for (final r in db.select('SELECT day, status, reason FROM attendance WHERE student = ? AND day >= ? ORDER BY day DESC', [k.bytes, from - day]))
      Mark(r['day'] as int, (r['status'] as int?) ?? 0, r['reason'] as String?),
  ];
  final to = term == null ? todayUtc() : (term.ends < todayUtc() ? term.ends : todayUtc());
  return Attendance(marks, weekdaysBetween(from, to));
}

// ---------- bands, results, reports ----------

class Band {
  Band(this.id, this.label, this.min, this.max);
  final String id;
  final String label;
  final int min;
  final int max;
}

List<Band> bandsOf(Db db, Kid k) => [
  for (final b in db.select('SELECT id, label, min, max FROM bands WHERE subject IS NULL AND (curriculum = ? OR ? IS NULL) ORDER BY position', [
    k.curriculum == null ? null : bytesOf(k.curriculum!),
    k.curriculum == null ? null : 1,
  ]))
    Band(hexOf(b['id']), (b['label'] as String?) ?? '', (b['min'] as int?) ?? 0, (b['max'] as int?) ?? 0),
];

String bandFor(List<Band> bands, int pct) {
  for (final b in bands) {
    if (pct >= b.min && pct <= b.max) return b.label;
  }
  return '';
}

class Work {
  Work(this.item, this.kind, this.title, this.subject, this.score, this.marks, this.when, this.scan, this.marker);
  final String item;
  final int kind;
  final String title;
  final String subject;
  final int score;
  final int marks;
  final int when;
  final bool scan;

  /// results.scan (hex), when the work was marked from a scanned paper.
  String? scanId;
  final int marker;
  int get pct => marks == 0 ? 0 : (score * 100 / marks).round();
}

/// Work released to guardians, newest first.
List<Work> resultsOf(Db db, Kid k) => [
  for (final r in db.select(
    '''
    SELECT r.item, r.kind, r.score, r.released, r.updated, r.scan, r.marker,
      coalesce(a.title, h.title, ex.name, CASE tk.kind WHEN 0 THEN 'Starting test' WHEN 1 THEN coalesce('Practice: ' || tp.name, 'Practice') END) AS title,
      coalesce(a.marks, h.marks, p.marks, tk.marks, 0) AS marks, sub.name AS subject, p.id AS paper
    FROM results r
    LEFT JOIN assessments a ON a.id = r.item
    LEFT JOIN homeworks h ON h.id = r.item
    LEFT JOIN papers p ON p.id = r.item
    LEFT JOIN exams ex ON ex.id = p.exam
    LEFT JOIN tasks tk ON tk.id = r.item
    LEFT JOIN topics tp ON tp.id = tk.topic
    LEFT JOIN allocations al ON al.id = coalesce(a.allocation, h.allocation)
    LEFT JOIN subjects sub ON sub.id = coalesce(al.subject, p.subject, tk.subject)
    WHERE r.student = ? AND r.released IS NOT NULL
    ORDER BY r.released DESC''',
    [k.bytes],
  ))
    Work(
      hexOf(r['item']),
      (r['kind'] as int?) ?? 0,
      r['paper'] != null ? '${r['subject'] ?? 'Paper'} · ${r['title'] ?? 'Exam'}' : (r['title'] as String?) ?? 'Work',
      (r['subject'] as String?) ?? '',
      (r['score'] as int?) ?? 0,
      (r['marks'] as int?) ?? 0,
      (r['released'] as int?) ?? (r['updated'] as int?) ?? 0,
      r['scan'] != null,
      (r['marker'] as int?) ?? 0,
    )..scanId = r['scan'] == null ? null : hexOf(r['scan']),
];

/// The scanned pages of a student's paper, in order (sheet ids, hex).
List<String> pagesOf(Db db, Kid k, String item) => [
  for (final r in db.select('SELECT id FROM sheets WHERE student = ? AND item = ? ORDER BY page', [k.bytes, bytesOf(item)])) hexOf(r['id']),
];

class Answer {
  Answer(this.score, this.marks, this.feedback, this.cuts);
  final int score;
  final int marks;
  final String feedback;

  /// Pictures of the answer cut from the scanned pages ("sheet/n").
  final List<String> cuts;
}

/// The answers to one piece of work, in the order they are on the paper.
List<Answer> answersOf(Db db, Kid k, String item) => [
  for (final r in answerRows(db, item, student: k.bytes))
    Answer((r['score'] as int?) ?? 0, (r['marks'] as int?) ?? 0, (r['feedback'] as String?) ?? '', cutsOf(r)),
];

class Report {
  Report(this.id, this.title, this.term, this.mean, this.band, this.rank, this.cohort, this.comment, this.remark, this.published, this.updated, this.stream, {this.exam, this.type = 1, this.student, this.bandSwatch});
  final String id;
  final String title;
  final String term;
  final int? mean;
  final String band;

  /// The swatch the grade is shown in (always the same for a grade of the scale), or null without a grade.
  final int? bandSwatch;
  final int? rank;
  final int? cohort;
  final String? comment;
  final String? remark;
  final int? published;
  final int updated;
  final String stream;

  /// The exam the report is of (none: the term report), its type (1 written test, 2 consolidated exam, 3 supplementary exam, 4 year average) and the student.
  final String? exam;
  final int type;
  final String? student;

  String get meanText => score(mean);

  /// A mark in percent: whole for a written test (as always), to a tenth for the types that are worked out from other exams (74.5%).
  String score(int? x) => x == null ? '—' : (type == 1 ? '${(x / 100).round()}%' : markText(x));
  String get position => rank == null ? '—' : '${ordinal(rank!)} of ${cohort ?? '—'}';
}

String ordinal(int n) {
  final t = n % 100;
  final s = (t >= 11 && t <= 13)
      ? 'th'
      : switch (n % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$n$s';
}

/// Published reports, newest first.
List<Report> reportsOf(Db db, Kid k) {
  final colours = BandColours(db);
  return [
  for (final r in db.select(
    '''
    SELECT r.*, e.name AS ename, e.type AS etype, t.name AS tname, b.label AS blabel
    FROM reports r LEFT JOIN exams e ON e.id = r.exam LEFT JOIN terms t ON t.id = r.term LEFT JOIN (SELECT id, label FROM bands UNION ALL SELECT id, label FROM school_bands) b ON b.id = r.band
    WHERE r.student = ? AND r.status = 1
    ORDER BY coalesce(r.published, r.updated) DESC''',
    [k.bytes],
  ))
    Report(
      hexOf(r['id']),
      r['ename'] == null ? 'Term report' : _reportName(r['ename'] as String),
      (r['tname'] as String?) ?? '',
      r['mean'] as int?,
      (r['blabel'] as String?) ?? '',
      r['rank'] as int?,
      r['cohort'] as int?,
      r['comment'] as String?,
      r['remark'] as String?,
      r['published'] as int?,
      (r['updated'] as int?) ?? 0,
      hexOf(r['stream']),
      exam: r['exam'] == null ? null : hexOf(r['exam']),
      type: (r['etype'] as int?) ?? 1,
      student: hexOf(r['student']),
      bandSwatch: colours.of(grade: colours.gradeOfStream(r['stream']), label: r['blabel'] as String?, band: r['band']),
    ),
  ];
}

/// "Opener exam" -> "Opener report".
String _reportName(String exam) => exam.toLowerCase().endsWith(' exam') ? '${exam.substring(0, exam.length - 5)} report' : '$exam report';

class ReportLine {
  ReportLine(this.subject, this.score, this.band, this.comment, this.teacher, {this.subjectId = '', this.swatch});
  final String subjectId;

  /// The swatch the grade is shown in, or null without a grade.
  final int? swatch;
  final String subject;
  final int? score;
  final String band;
  final String comment;
  final String teacher;
}

List<ReportLine> linesOf(Db db, String report) {
  final colours = BandColours(db);
  final grade = colours.gradeOfStream(db.value('SELECT stream FROM reports WHERE id = ?', [bytesOf(report)]));
  return [
  for (final r in db.select(
    '''
    SELECT sub.name AS subject, l.subject AS sid, l.band AS bid, l.score, b.label AS band, l.comment, u.name AS teacher
    FROM lines l LEFT JOIN subjects sub ON sub.id = l.subject LEFT JOIN (SELECT id, label FROM bands UNION ALL SELECT id, label FROM school_bands) b ON b.id = l.band LEFT JOIN users u ON u.id = l.teacher
    WHERE l.report = ? ORDER BY sub.position, sub.name''',
    [bytesOf(report)],
  ))
    ReportLine(
      (r['subject'] as String?) ?? 'Subject',
      r['score'] as int?,
      (r['band'] as String?) ?? '',
      (r['comment'] as String?) ?? '',
      (r['teacher'] as String?) ?? '',
      subjectId: r['sid'] == null ? '' : hexOf(r['sid']),
      swatch: colours.of(grade: grade, subject: r['sid'] == null ? null : hexOf(r['sid']), label: r['band'] as String?, band: r['bid']),
    ),
  ];
}

// ---------- fees ----------

class Invoice {
  Invoice(this.id, this.number, this.name, this.total, this.waived, this.paid, this.due, this.status, this.structure);
  final String id;
  final int number;
  final String name;
  final int total;
  final int waived;
  final int paid;
  final int due;
  final int status;
  final String? structure;
  int get billed => total - waived;
  int get balance => (billed - paid).clamp(0, billed < 0 ? 0 : billed);
}

/// Invoices (not cancelled), newest first.
List<Invoice> invoicesOf(Db db, Kid k) => [
  for (final r in db.select(
    '''
    SELECT i.id, i.number, i.total, i.waived, i.due, i.status, i.structure, coalesce(s.name, (SELECT group_concat(j.name, ', ') FROM items t JOIN subjects j ON j.id = t.subject WHERE t.invoice = i.id)) AS sname,
      coalesce((SELECT sum(amount) FROM settlements WHERE invoice = i.id), 0) AS paid
    FROM invoices i LEFT JOIN structures s ON s.id = i.structure
    WHERE i.student = ? AND i.status IN (0, 1, 2)
    ORDER BY i.created DESC, i.number DESC''',
    [k.bytes],
  ))
    Invoice(
      hexOf(r['id']),
      (r['number'] as int?) ?? 0,
      (r['sname'] as String?) ?? 'School fees',
      (r['total'] as int?) ?? 0,
      (r['waived'] as int?) ?? 0,
      (r['paid'] as int?) ?? 0,
      (r['due'] as int?) ?? 0,
      (r['status'] as int?) ?? 0,
      r['structure'] == null ? null : hexOf(r['structure']),
    ),
];

Invoice? invoiceById(Db db, String id) {
  final st = db.value('SELECT student FROM invoices WHERE id = ?', [bytesOf(id)]);
  if (st == null) return null;
  final k = kidOf(db, hexOf(st));
  if (k == null) return null;
  return invoicesOf(db, k).where((i) => i.id == id).firstOrNull;
}

class Line2 {
  Line2(this.name, this.amount, this.fee);
  final String name;
  final int amount;
  final String? fee;
}

List<Line2> itemsOf(Db db, String invoice) => [
  for (final r in db.select('SELECT name, amount, fee FROM items WHERE invoice = ? ORDER BY amount DESC, name', [bytesOf(invoice)]))
    Line2((r['name'] as String?) ?? '', (r['amount'] as int?) ?? 0, r['fee'] == null ? null : hexOf(r['fee'])),
];

class Paid {
  Paid(this.id, this.amount, this.method, this.reference, this.payer, this.paid, this.invoice);
  final String id;
  final int amount;
  final int method;
  final String reference;
  final String payer;
  final int paid;
  final int? invoice;
  String get how => methodName(method);
}

String methodName(int m) => switch (m) {
  0 => 'Cash',
  1 => 'M-Pesa',
  2 => 'Bank',
  3 => 'Cheque',
  4 => 'Card',
  5 => 'Other',
  _ => 'Payment',
};

/// Payments for this child (not reversed), newest first.
List<Paid> paymentsOf(Db db, Kid k) => [
  for (final r in db.select(
    '''
    SELECT p.id, p.amount, p.method, p.reference, p.payer, p.paid,
      (SELECT i.number FROM settlements se JOIN invoices i ON i.id = se.invoice WHERE se.payment = p.id LIMIT 1) AS inv
    FROM payments p WHERE p.student = ? AND p.status != 2 ORDER BY p.paid DESC''',
    [k.bytes],
  ))
    Paid(
      hexOf(r['id']),
      (r['amount'] as int?) ?? 0,
      (r['method'] as int?) ?? 0,
      (r['reference'] as String?) ?? '',
      (r['payer'] as String?) ?? '',
      (r['paid'] as int?) ?? 0,
      r['inv'] as int?,
    ),
];

class Optional {
  Optional(this.fee, this.name, this.amount, this.chosen, this.billed);
  final String fee;
  final String name;
  final int amount;
  final bool chosen;

  /// Already on the invoice.
  final bool billed;
}

/// Optional fee lines of the invoice's structure, and whether the child takes each.
List<Optional> optionalsOf(Db db, Kid k, Invoice inv) {
  if (inv.structure == null) return const [];
  return [
    for (final r in db.select(
      '''
      SELECT f.id, f.name, f.amount,
        EXISTS (SELECT 1 FROM choices c WHERE c.student = ? AND c.fee = f.id) AS chosen,
        EXISTS (SELECT 1 FROM items i WHERE i.invoice = ? AND i.fee = f.id) AS billed
      FROM fees f WHERE f.structure = ? AND f.optional = 1 ORDER BY f.position''',
      [k.bytes, bytesOf(inv.id), bytesOf(inv.structure!)],
    ))
      Optional(hexOf(r['id']), (r['name'] as String?) ?? '', (r['amount'] as int?) ?? 0, r['chosen'] == 1 || r['billed'] == 1, r['billed'] == 1),
  ];
}

// ---------- timetable ----------

class Period {
  Period(this.id, this.name, this.starts, this.ends, this.kind);
  final String id;
  final String name;
  final int starts;
  final int ends;

  /// 0 lesson, 1 break, 2 lunch, 3 other.
  final int kind;
}

class Slot {
  Slot(this.day, this.period, this.span, this.subject, this.teacher, this.room, this.starts, this.ends);
  final int day;
  final String period;
  final int span;
  final String subject;
  final String teacher;
  final String? room;
  final int starts;
  final int ends;
}

class Week {
  Week(this.periods, this.slots, this.name);
  final List<Period> periods;
  final List<Slot> slots;
  final String name;
  List<Slot> on(int weekday) => slots.where((s) => s.day == weekday).toList()..sort((a, b) => a.starts.compareTo(b.starts));
}

/// The published timetable for the child's class.
Week weekOf(Db db, Kid k) {
  if (k.stream == null) return Week(const [], const [], '');
  final takes = Takes.of(db);
  final all = db.select(
    '''
    SELECT sl.day, sl.period, sl.span, sl.room, p.starts, p.ends, p.schedule, a.subject AS sid, a.member, sub.name AS subject, u.name AS teacher, t.name AS tname
    FROM slots sl
    JOIN timetables t ON t.id = sl.timetable AND t.status = 1
    JOIN periods p ON p.id = sl.period
    JOIN allocations a ON a.id = sl.allocation
    LEFT JOIN subjects sub ON sub.id = a.subject
    LEFT JOIN users u ON u.id = a.teacher
    WHERE a.stream = ?
    ORDER BY sl.day, p.starts''',
    [bytesOf(k.stream!)],
  );
  // only the subjects this child takes (compulsory ones, the optional ones chosen, and the member of a joint subject they chose)
  final rows = [for (final r in all) if (r['sid'] == null || takes.attends(k.id, hexOf(r['sid']), r['member'] == null ? null : hexOf(r['member']))) r];
  // the bell times the lessons sit in (a class whose bell times changed since still has its lessons in the old ones)
  final own = scheduleOfLessons(db, [for (final r in rows) r['period']]);
  final schedule = own != null ? bytesOf(own) : (k.schedule != null ? bytesOf(k.schedule!) : null);
  final periods = schedule == null
      ? <Period>[]
      : [
          for (final p in db.select('SELECT id, name, starts, ends, kind FROM periods WHERE schedule = ? ORDER BY position', [schedule]))
            Period(hexOf(p['id']), (p['name'] as String?) ?? '', (p['starts'] as int?) ?? 0, (p['ends'] as int?) ?? 0, (p['kind'] as int?) ?? 0),
        ];
  return Week(periods, [
    for (final r in rows)
      Slot(
        (r['day'] as int?) ?? 0,
        hexOf(r['period']),
        (r['span'] as int?) ?? 1,
        (r['subject'] as String?) ?? 'Lesson',
        (r['teacher'] as String?) ?? '',
        r['room'] as String?,
        (r['starts'] as int?) ?? 0,
        (r['ends'] as int?) ?? 0,
      ),
  ], (rows.firstOrNull?['tname'] as String?) ?? '');
}

// ---------- teachers, health ----------

class Teacher {
  Teacher(this.id, this.name, this.phone, this.what, this.me);
  final String id;
  final String name;
  final String phone;
  final List<String> what;
  final bool me;
}

/// The class teacher first, then subject teachers, each once.
List<Teacher> teachersOf(Db db, Kid k, String me) {
  if (k.stream == null) return const [];
  final st = bytesOf(k.stream!);
  final by = <String, Teacher>{};
  Teacher get(Object? id, Object? name, Object? phone) {
    final h = hexOf(id);
    return by.putIfAbsent(h, () => Teacher(h, (name as String?) ?? 'Teacher', (phone as String?) ?? '', [], h == me));
  }

  for (final r in db.select(
    '''
    SELECT r.holder, ro.name AS role, u.name, u.phone FROM relations r
    JOIN roles ro ON ro.id = r.role AND ro.enabled = 1 AND ro.source = 0
    JOIN users u ON u.id = r.holder
    WHERE r.resource = 2 AND r.object = ? AND r.kind = 0 AND r.expires IS NULL''',
    [st],
  )) {
    get(r['holder'], r['name'], r['phone']).what.add((r['role'] as String?) ?? 'Class teacher');
  }
  for (final r in db.select(
    '''
    SELECT a.teacher, u.name, u.phone, sub.name AS subject FROM allocations a
    JOIN users u ON u.id = a.teacher LEFT JOIN subjects sub ON sub.id = a.subject
    WHERE a.stream = ? ORDER BY sub.position, sub.name''',
    [st],
  )) {
    get(r['teacher'], r['name'], r['phone']).what.add((r['subject'] as String?) ?? 'Teaching');
  }
  return by.values.toList();
}

class Condition {
  Condition(this.name, this.severity, this.notes, this.created);
  final String name;
  final int severity;
  final String notes;
  final int created;
}

class Visit {
  Visit(this.complaint, this.treatment, this.outcome, this.time, this.notified);
  final String complaint;
  final String treatment;
  final int outcome;
  final int time;
  final int? notified;

  /// Still resting in the sick bay (outcome 3).
  bool get open => outcome == 3;
}

String outcomeWords(int o) => switch (o) {
  0 => 'back to class',
  1 => 'sent home',
  2 => 'taken to hospital',
  _ => 'in the sick bay now',
};

List<Condition> conditionsOf(Db db, Kid k) => [
  for (final r in db.select('SELECT name, severity, notes, created FROM conditions WHERE student = ? ORDER BY severity DESC, created DESC', [k.bytes]))
    Condition((r['name'] as String?) ?? '', (r['severity'] as int?) ?? 0, (r['notes'] as String?) ?? '', (r['created'] as int?) ?? 0),
];

List<Visit> visitsOf(Db db, Kid k) => [
  for (final r in db.select('SELECT complaint, treatment, outcome, time, notified FROM visits WHERE student = ? ORDER BY time DESC', [k.bytes]))
    Visit((r['complaint'] as String?) ?? '', (r['treatment'] as String?) ?? '', (r['outcome'] as int?) ?? 0, (r['time'] as int?) ?? 0, r['notified'] as int?),
];

/// Incidents the school has told guardians about.
int incidentsOf(Db db, Kid k) => db.count('SELECT count(*) FROM incidents WHERE student = ? AND notified IS NOT NULL', [k.bytes]);

/// What the user did on this device that the school has not confirmed yet ("what" lines).
Set<String> pendingWhats(Db db) {
  if (!db.hasTable('changes')) return const {};
  return {
    for (final c in db.select('SELECT "values" FROM changes WHERE status IN (0, 1)'))
      if (c['values'] is String) ((jsonDecode(c['values'] as String) as Map)['what'] as String?) ?? '',
  };
}

extension Amount on SchoolCtx {
  /// "KSh 12,400" (cents only when there are any).
  String amount(int cents) => '$currency ${cents % 100 == 0 ? _whole.format(cents ~/ 100) : _cents.format(cents / 100)}';
}

final _whole = NumberFormat('#,##0');
final _cents = NumberFormat('#,##0.00');
