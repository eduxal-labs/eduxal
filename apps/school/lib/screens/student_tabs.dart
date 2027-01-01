// The tabs of the student's page (student_page.dart): the bar (words when they fit, icons with the open tab's name when they do not), and
// Overview, Guardians, Subjects, Exams, Assessments, Assignments and Homework. Each tab is built, and reads its data, only when it is open.
//
// How the work is split: the app keeps two kinds of work, assessments and homeworks. Assessments is the first. What the app also calls an
// assignment is a homework, so Assignments are the homeworks with one set of questions for the whole class (`shared`), and Homework the
// homeworks where each student has their own questions. Every piece of work is in exactly one of the three tabs.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/access.dart' show Place, Scope;
import '../data/identifiers.dart';
import '../data/ids.dart';
import '../data/takes.dart';
import '../exams/results/student_results.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart' show PersonKind, PersonPhoto;
import '../ui/scope.dart';
import 'boarding_data.dart';
import 'classes.dart' show openWork;
import 'classes_data.dart';
import 'classes_work.dart' show NewWorkPage;
import 'fees_edit.dart' show openStudentFees;
import 'file_queue.dart' show QueuedPhotos;
import 'grades_class.dart' show rowMenu;
import 'office_a_common.dart' show PlusButton, phoneShort;
import 'office_a_students.dart';
import 'records.dart' show recordsOfStudent;
import 'records_data.dart' show boardingOn;
import 'student_manage.dart';
import 'student_page.dart' show StudentHead, callGuardian, genderWord, guardianKind;
import 'student_signin.dart';
import 'subjects.dart' show StudentSubjects;
import 'transfers.dart';

// ---------- the bar ----------

typedef StudentTabDef = ({String key, String label, IconData icon});

const studentTabList = <StudentTabDef>[
  (key: 'overview', label: 'Overview', icon: LucideIcons.layoutGrid),
  (key: 'guardians', label: 'Guardians', icon: LucideIcons.users),
  (key: 'subjects', label: 'Subjects', icon: LucideIcons.bookOpen),
  (key: 'exams', label: 'Exams', icon: LucideIcons.fileText),
  (key: 'assessments', label: 'Assessments', icon: LucideIcons.clipboardCheck),
  (key: 'assignments', label: 'Assignments', icon: LucideIcons.fileCheck),
  (key: 'homework', label: 'Homework', icon: LucideIcons.house),
];

/// The tabs as words; where the words do not fit, as icons (each with its name as a tooltip and for screen readers) and the open tab's name
/// is shown on the page under them ([StudentTabFrame]).
class StudentTabBar extends StatefulWidget {
  const StudentTabBar({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<StudentTabBar> createState() => _StudentTabBarState();

  /// Whether the words fit in [room] at this text size.
  static bool wordsFit(BuildContext context, double room) => _fits(context, room);
}

bool _fits(BuildContext context, double room) {
  final scaler = MediaQuery.textScalerOf(context);
  final style = Ex.text(size: 13, weight: FontWeight.w600);
  var total = 8.0;
  for (final t in studentTabList) {
    total += (TextPainter(text: TextSpan(text: t.label, style: style), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)..layout()).width + 24;
  }
  return total <= room;
}

class _StudentTabBarState extends State<StudentTabBar> {
  final _open = GlobalKey();
  String get value => widget.value;
  ValueChanged<String> get onChanged => widget.onChanged;

  @override
  void didUpdateWidget(StudentTabBar old) {
    super.didUpdateWidget(old);
    // the open icon stays in view when the row scrolls sideways
    if (old.value != widget.value) WidgetsBinding.instance.addPostFrameCallback((_) => _open.currentContext == null ? null : Scrollable.ensureVisible(_open.currentContext!, duration: const Duration(milliseconds: 200), alignment: 0.5));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (_fits(context, box.maxWidth)) {
        return Segments<String>(items: [for (final t in studentTabList) (t.key, t.label)], value: value, onChanged: onChanged);
      }
      const cell = 44.0;
      final need = cell * studentTabList.length + 8;
      final track = Container(
        key: const Key('student-tabs-icons'),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFEBEDF1), borderRadius: BorderRadius.circular(Rad.button)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in studentTabList)
              Semantics(
                key: t.key == value ? _open : null,
                button: true,
                selected: t.key == value,
                label: t.label,
                excludeSemantics: true,
                child: ExHint(
                  message: t.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Rad.button - 3),
                    onTap: () => onChanged(t.key),
                    child: Container(
                      width: box.maxWidth.isFinite && need <= box.maxWidth ? (box.maxWidth - 8) / studentTabList.length : cell,
                      height: cell,
                      decoration: t.key == value ? BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(Rad.button - 3), border: Border.all(color: Ex.line3)) : null,
                      child: Icon(t.icon, size: 20, color: t.key == value ? Ex.ink : kMuted),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
      if (box.maxWidth.isFinite && need <= box.maxWidth) return track;
      return Align(alignment: Alignment.centerLeft, child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: track));
    },
  );
}

/// Round the body of a tab: a narrow column on wide screens, and (when the bar shows icons only) the open tab's name at the top.
class StudentTabFrame extends StatelessWidget {
  const StudentTabFrame({super.key, required this.tab, required this.child});
  final String tab;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return LayoutBuilder(
      builder: (context, box) {
        final icons = !StudentTabBar.wordsFit(context, box.maxWidth);
        final name = studentTabList.firstWhere((t) => t.key == tab).label;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icons) Padding(padding: const EdgeInsets.only(top: 6, bottom: 2, left: 4), child: Semantics(header: true, child: Text(name, style: Ex.heading(size: 17)))),
            if (wide && tab != 'overview') Align(alignment: Alignment.topLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920), child: child)) else child,
          ],
        );
      },
    );
  }
}

/// A tab with nothing in it: one line, and the button that adds something when the person may.
class TabEmpty extends StatelessWidget {
  const TabEmpty(this.text, {super.key, this.label, this.icon = Icons.add, this.onPressed});
  final String text;
  final String? label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Ex.white, border: Border.all(color: kCardBorder), borderRadius: BorderRadius.circular(18)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: Ex.text(size: 14.5, color: kMuted)),
        if (onPressed != null && label != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)), onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label!)),
        ],
      ],
    ),
  );
}

// ---------- Overview ----------

class _Over {
  _Over({required this.att, required this.absences, required this.report, required this.conditions, required this.subject, required this.mastery, required this.weak, required this.toReview});
  final double? att;
  final List<Map<String, Object?>> absences;
  final Map<String, Object?>? report;
  final List<Map<String, Object?>> conditions;
  final Taught? subject;
  final double? mastery;
  final String? weak;
  final int toReview;
}

/// The few things that matter (what needs attention, attendance, the last exam), then everything else the page ever showed, each in its place.
class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key, required this.student, required this.name, required this.stream, required this.head});
  final String student;
  final String name;
  final String? stream;
  final StudentHead head;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(student);
    return SchoolWatch<_Over>(
      tables: {...classTables, 'conditions', 'reports', 'exams', 'answers', 'attendance'},
      query: (db, s) {
        final a = s.access;
        final from = (currentTerm(db)?['starts'] as int?) ?? 0;
        final subject = stream == null ? null : taught(db, a, stream: stream).firstOrNull;
        var review = 0;
        if (stream != null) {
          for (final w in works(db, a, stream: stream)) {
            review += db.count('SELECT count(*) FROM answers a WHERE a.student = ? AND a.item = ? AND a.unsure IS NOT NULL', [id, bytesOf(w.id)]);
          }
        }
        return _Over(
          att: stream == null ? null : attendanceRate(db, stream!, student),
          absences: db.select('SELECT day, status, reason FROM attendance WHERE student = ? AND day >= ? ORDER BY day DESC', [id, from]),
          report: db.first('SELECT r.mean, r.rank, r.cohort, e.name AS ename FROM reports r LEFT JOIN exams e ON e.id = r.exam WHERE r.student = ? AND r.mean IS NOT NULL ORDER BY r.updated DESC LIMIT 1', [id]),
          conditions: db.select('SELECT name, notes, severity FROM conditions WHERE student = ? ORDER BY severity DESC', [id]),
          subject: subject,
          mastery: subject == null ? null : mastery(db, subject.subject, student: student),
          weak: subject == null ? null : weakestTopic(db, subject.subject, student),
          toReview: review,
        );
      },
      builder: (context, o) => _build(context, s, o),
    );
  }

  Widget _build(BuildContext context, SchoolCtx s, _Over o) {
    final wide = isWide(context);
    final a = s.access;
    final d = head;
    final st = d.st!;
    final current = d.current;
    final chain = <Place>[(scope: Scope.student, object: student), if (stream != null) (scope: Scope.stream, object: stream!)];
    final status = (st['status'] as int?) ?? 0;
    final boarding = boardingOn(s.db);
    final boarder = st['lodging'] == 1 || (st['lodging'] == null && d.bed != null);
    final away = o.absences.where((r) => r['status'] != Att.late && r['status'] != Att.leftEarly).length;
    final notInApp = d.guardians.where((g) => g['member'] != 1).length;
    final flagged = d.ids.where((i) => curriculumNumbers(s.db).any((c) => c.scheme == i['scheme'] && c.check(i['value'] as String) != null)).length;
    final subName = o.subject == null ? null : shortSubject(o.subject!.subjectName);
    final r = o.report;

    final attention = <Attention>[
      if (o.toReview > 0) (text: '${plural(o.toReview, 'result')} to review', tone: Tone.wait),
      if (current == null && status == 0) (text: 'Not placed in a class', tone: Tone.wait),
      if (boarding && status == 0 && boarder && d.bed == null) (text: 'Boarder with no bed yet', tone: Tone.wait),
      if (d.guardians.isEmpty && d.pending.isEmpty) (text: 'No guardian yet', tone: Tone.wait),
      if (notInApp > 0) (text: notInApp == 1 ? '1 guardian is not in the app yet' : '$notInApp guardians are not in the app yet', tone: Tone.wait),
      if (flagged > 0) (text: 'A curriculum number is not a whole number', tone: Tone.wait),
    ];
    final facts = <KeyFact>[
      KeyFact('Attendance', pct(o.att), tone: o.att != null && away == 0 ? Tone.ok : null),
      KeyFact('Days absent', '$away', tone: away > 0 ? Tone.wait : null),
      if (r != null) KeyFact(r['rank'] == null ? '${r['ename'] ?? 'Last exam'}' : '${r['ename'] ?? 'Last exam'} · ${ordinal(r['rank'] as int)} of ${r['cohort']}', '${((r['mean'] as int) / 100).round()}%', tone: Tone.ok),
      if (subName != null) KeyFact('$subName mastery', pct(o.mastery == null ? null : o.mastery! / 100), tone: (o.mastery ?? 100) < 60 ? Tone.wait : null),
    ];

    final health = o.conditions.isEmpty
        ? null
        : Group(
            title: 'For emergencies',
            top: 0,
            children: [
              for (final c in o.conditions)
                Item(
                  icon: Icons.warning_amber_rounded,
                  tint: (c['severity'] as int? ?? 0) >= 2 ? Tint.red : Tint.amber,
                  title: c['name'] as String? ?? 'Condition',
                  tag: (c['severity'] as int? ?? 0) >= 2 ? 'Critical' : null,
                  tagTint: Tint.red,
                  meta: c['notes'] as String?,
                ),
            ],
          );
    final absences = o.absences.isEmpty ? null : _Absences(rows: o.absences);
    final mayFees = a.anywhere('invoices', 'statement') || a.anywhere('invoices', 'charge');
    final fees = mayFees
        ? Group(title: 'Fees', top: 20, children: [Item(icon: LucideIcons.wallet, title: 'Fee account', meta: 'Open it in Finance', chevron: true, onTap: () => openStudentFees(context, student))])
        : null;
    final house = boarding && d.bed != null
        ? Group(title: 'House and bed', top: 20, children: [Item(icon: LucideIcons.bedDouble, title: '${d.bed!['hname']}', meta: '${d.bed!['cname']}')])
        : null;

    final earlier = d.places.where((p) => p['left'] != null).toList();
    final history = earlier.isEmpty
        ? null
        : Group(
            title: 'Earlier classes',
            top: 20,
            count: earlier.length,
            children: [
              for (final p in earlier) Item(icon: Icons.groups_outlined, tint: Tint.muted, title: streamName(s.db, hexOf(p['stream'])), meta: '${date(p['joined'] as int?)} to ${date(p['left'] as int?)}'),
            ],
          );

    final detailRows = <Widget>[
      ?signInItem(context, student: student, name: (st['name'] as String).split(' ').first, user: st['user'], chain: chain),
      for (final i in d.ids) _numberRow(context, s, i, chain),
      if (numberForStream(s.db, stream) case final cn?
          when a.can('identifiers', 'add', chain) && !d.ids.any((i) => i['scheme'] == cn.scheme))
        Item(
          icon: Icons.badge_outlined,
          tint: Tint.muted,
          title: 'No ${cn.label.toLowerCase()} yet',
          meta: 'Asked for by the curriculum · optional',
          trailing: PlusButton(tooltip: 'Add ${cn.label.toLowerCase()}', onPressed: () => addNumberTo(context, student, name, cn)),
        ),
    ];
    final details = Group(
      title: 'Details',
      top: 20,
      children: [
        InfoRow('Admission number', '${st['number']}'),
        InfoRow('Admitted', date(st['created'] as int?)),
        if (current != null) InfoRow('In ${streamName(s.db, hexOf(current['stream']))} since', date(current['joined'] as int?)),
        InfoRow('Gender', genderWord(st['gender'])),
        InfoRow('Date of birth', st['born'] == null ? 'Not given' : date(st['born'] as int)),
        if (boarding) InfoRow('Day or boarding', lodgingWords[boarder ? 1 : 0]),
        ...detailRows,
      ],
    );
    final mine = a.children.contains(student)
        ? const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Note('You can edit their marks and attendance because you teach them. Because they are your child, each edit is noted for the head.', tint: Tint.muted),
          )
        : null;

    final left = <Widget>[
      NeedsAttention(attention),
      ?health,
      Padding(padding: EdgeInsets.only(top: health == null ? 0 : 14), child: KeyFacts(facts)),
      ?absences,
      ?house,
      recordsOfStudent(context, student),
      ?fees,
    ];
    final right = <Widget>[
      ?transferGroup(context, d.transfer, chain),
      QueuedPhotos(under: 'students/$student/photo', title: 'Photo on this device'),
      details,
      ?history,
      ?mine,
    ];
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
          const SizedBox(width: 24),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...right])),
        ],
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...left, ...right]);
  }

  Widget _numberRow(BuildContext context, SchoolCtx s, Map<String, Object?> i, List<Place> chain) {
    final a = s.access;
    final cn = curriculumNumbers(s.db).where((c) => c.scheme == i['scheme']).firstOrNull;
    final canEdit = a.can('identifiers', 'edit', chain), canRemove = a.can('identifiers', 'remove', chain);
    final bad = cn != null && cn.check(i['value'] as String) != null;
    return Item(
      icon: Icons.badge_outlined,
      tint: bad ? Tint.amber : Tint.ink,
      title: i['value'] as String,
      // saved before the curriculum turned to whole numbers: kept, but flagged
      meta: bad ? '${cn.label} · not a whole number, needs a fix' : schemeLabel(s.db, i['scheme'] as String),
      onTap: (canEdit && cn != null) || canRemove ? () => editNumber(context, student, name, i, canEdit ? cn : null, canRemove: canRemove) : null,
    );
  }
}

/// The days away and late this term: the last few, and the rest on a tap.
class _Absences extends StatefulWidget {
  const _Absences({required this.rows});
  final List<Map<String, Object?>> rows;
  @override
  State<_Absences> createState() => _AbsencesState();
}

class _AbsencesState extends State<_Absences> {
  bool _all = false;
  static const _few = 5;
  @override
  Widget build(BuildContext context) {
    final rows = _all ? widget.rows : widget.rows.take(_few).toList();
    return Group(
      title: 'Absences and late days',
      top: 20,
      count: widget.rows.length,
      children: [
        for (final a in rows)
          Item(
            icon: a['status'] == Att.late || a['status'] == Att.leftEarly ? Icons.schedule : Icons.event_busy_outlined,
            tint: a['status'] == Att.late || a['status'] == Att.leftEarly ? Tint.amber : Tint.red,
            title: '${longDay(a['day'] as int)} · ${a['status'] == Att.late ? 'late' : a['status'] == Att.leftEarly ? 'left early' : 'absent'}',
            meta: (a['reason'] as String?) ?? (a['status'] == Att.late || a['status'] == Att.leftEarly ? 'Reason not given' : 'Reason not known yet'),
          ),
        if (widget.rows.length > _few) Item(icon: _all ? LucideIcons.chevronUp : LucideIcons.chevronDown, tint: Tint.muted, title: _all ? 'Show fewer' : 'Show all ${widget.rows.length}', onTap: () => setState(() => _all = !_all)),
      ],
    );
  }
}

// ---------- Guardians ----------

/// Each guardian with the relation, a phone to call, who pays, and whether they have joined the app or are invited; add and edit.
class GuardiansTab extends StatelessWidget {
  const GuardiansTab({super.key, required this.student, required this.name, required this.stream, required this.head});
  final String student;
  final String name;
  final String? stream;
  final StudentHead head;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = s.access;
    final chain = <Place>[(scope: Scope.student, object: student), if (stream != null) (scope: Scope.stream, object: stream!)];
    final canLink = a.can('guardians', 'link', chain);
    final canFlags = a.can('guardians', 'flags', chain);
    final canUnlink = a.can('guardians', 'unlink', chain);
    final d = head;
    if (d.guardians.isEmpty && d.pending.isEmpty) {
      return TabEmpty('No guardian yet. Invite one so the family gets the app.', label: 'Invite a guardian', icon: LucideIcons.userPlus, onPressed: canLink ? () => addGuardianPage(context, student, name) : null);
    }
    Widget flags(Map<String, Object?> g) => Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (g['primary'] == 1) const Pill('Main contact', tint: Tint.teal),
        if (g['fees'] == 1) const Pill('Pays fees', tint: Tint.ink),
        if (g['pickup'] == 1) const Pill('May collect', tint: Tint.ink),
      ],
    );
    return Group(
      title: '',
      top: 8,
      trailing: canLink ? PlusButton(tooltip: 'Invite a guardian', onPressed: () => addGuardianPage(context, student, name), make: Make('guardians', context: {'student': student})) : null,
      children: [
        for (final g in d.guardians)
          Item(
            icon: Icons.family_restroom_outlined,
            leading: PersonPhoto(kind: PersonKind.user, id: hexOf(g['user']), name: g['name'] as String, size: 40),
            title: g['name'] as String,
            tag: g['member'] == 1 ? 'Joined' : 'Invited',
            tagTint: g['member'] == 1 ? Tint.teal : Tint.amber,
            meta: '${guardianKind(g['kind'])} · ${phoneShort(g['phone'] as String?)}',
            footer: g['primary'] == 1 || g['fees'] == 1 || g['pickup'] == 1 ? flags(g) : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (((g['phone'] as String?) ?? '').isNotEmpty) Tip(icon: Icons.call_outlined, label: 'Call ${(g['name'] as String).split(' ').first}', onPressed: () => callGuardian(context, g['name'] as String, g['phone'] as String)),
                ?rowMenu([
                  if (canFlags) ('edit', 'Edit', false),
                  if (canUnlink) ('remove', 'Remove', true),
                ], (v) => editGuardian(context, student, name, g, canFlags: v == 'edit', canUnlink: v == 'remove')),
              ],
            ),
          ),
        for (final p in d.pending)
          Item(
            icon: Icons.person_add_alt,
            tint: Tint.amber,
            title: p.name.isEmpty ? (nameFor(context, p.phone) ?? phoneShort(p.phone)) : p.name,
            waiting: true,
            meta: '${guardianKinds[p.kind.toInt()] ?? 'Guardian'} · ${phoneShort(p.phone)} · invite goes out when the school confirms',
          ),
      ],
    );
  }
}

// ---------- Subjects ----------

/// What the student takes, each with its teacher; the optional ones (and a joint subject's choice) are changed here.
class SubjectsTab extends StatelessWidget {
  const SubjectsTab({super.key, required this.student, required this.stream});
  final String student;
  final String? stream;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    if (stream == null) {
      final may = s.access.anywhere('placements', 'place');
      return TabEmpty('Not in a class, so no subjects yet.', label: 'Place in a class', icon: Icons.swap_horiz, onPressed: may ? () => moveStudent(context, student, (s.db.value('SELECT name FROM students WHERE id = ?', [bytesOf(student)]) as String?) ?? 'the student', null) : null);
    }
    return StudentSubjects(student: student, bare: true);
  }
}

// ---------- Exams ----------

class ExamsTab extends StatelessWidget {
  const ExamsTab({super.key, required this.student});
  final String student;
  @override
  Widget build(BuildContext context) => StudentExams(student: student);
}

// ---------- Assessments, Assignments, Homework ----------

enum WorkKind { assessments, assignments, homework }

class _Piece {
  _Piece(this.id, this.title, this.subject, this.marks, this.date, this.score, this.marked, this.absent, this.hw);
  final String id, title, subject;
  final int marks;
  final int date;
  final int? score;
  final bool marked, absent, hw;
}

/// The work of one kind that was set to this student's classes, with its state, the mark and the date; a tap opens the piece of work.
class WorkTab extends StatefulWidget {
  const WorkTab({super.key, required this.student, required this.kind});
  final String student;
  final WorkKind kind;
  @override
  State<WorkTab> createState() => _WorkTabState();
}

class _WorkTabState extends State<WorkTab> {
  bool _earlier = false;

  String get _words => switch (widget.kind) {
    WorkKind.assessments => 'assessments',
    WorkKind.assignments => 'assignments',
    WorkKind.homework => 'homework',
  };

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final id = bytesOf(widget.student);
    return SchoolWatch<({List<_Piece> rows, int from, List<Taught> mine})>(
      tables: const {'assessments', 'homeworks', 'allocations', 'subjects', 'results', 'absences', 'placements', 'takes', 'terms', 'streams', 'teachers'},
      query: (db, s) {
        final from = (currentTerm(db)?['starts'] as int?) ?? 0;
        final takes = Takes.of(db);
        final table = widget.kind == WorkKind.assessments ? 'assessments' : 'homeworks';
        final shared = switch (widget.kind) {
          WorkKind.assessments => '',
          WorkKind.assignments => 'AND w.shared = 1',
          WorkKind.homework => 'AND (w.shared IS NULL OR w.shared <> 1)',
        };
        final rows = <_Piece>[];
        for (final r in db.select(
          '''SELECT w.id, w.title, w.marks, w.due, w.created, sub.id AS sid, sub.name AS subject, r.score, r.status AS rstatus,
                    (SELECT count(*) FROM absences b WHERE b.item = w.id AND b.student = ?) AS absent
             FROM $table w JOIN allocations al ON al.id = w.allocation JOIN subjects sub ON sub.id = al.subject
             LEFT JOIN results r ON r.item = w.id AND r.student = ?
             WHERE al.stream IN (SELECT stream FROM placements WHERE student = ? AND "left" IS NULL)
               AND NOT (w.accepted IS NULL AND w.shared IS NOT NULL) $shared
             ORDER BY coalesce(w.due, w.created) DESC''',
          [id, id, id],
        )) {
          if (!takes.takes(widget.student, hexOf(r['sid']))) continue;
          rows.add(_Piece(hexOf(r['id']), (r['title'] as String?) ?? 'Work', (r['subject'] as String?) ?? '', (r['marks'] as int?) ?? 0, (r['due'] as int?) ?? (r['created'] as int?) ?? 0, r['score'] as int?, ((r['rstatus'] as int?) ?? 0) > 0, ((r['absent'] as int?) ?? 0) > 0, widget.kind != WorkKind.assessments));
        }
        final stream = db.value('SELECT stream FROM placements WHERE student = ? AND "left" IS NULL LIMIT 1', [id]);
        return (rows: rows, from: from, mine: stream == null ? const <Taught>[] : taught(db, s.access, stream: hexOf(stream)));
      },
      builder: (context, v) {
        final thisTerm = v.rows.where((p) => p.date >= v.from).toList();
        final shown = _earlier ? v.rows : thisTerm;
        final before = v.rows.length - thisTerm.length;
        final can = v.mine.isNotEmpty;
        if (v.rows.isEmpty) {
          return TabEmpty(
            'No $_words yet.',
            label: can ? 'Set new work' : null,
            onPressed: can
                ? () => go(context, NewWorkPage(homework: widget.kind != WorkKind.assessments, allocation: v.mine.first.allocation))
                : null,
          );
        }
        return Group(
          title: _earlier ? 'All $_words' : 'This term',
          top: 8,
          count: shown.length,
          empty: 'No $_words this term.',
          children: [
            for (final p in shown)
              Item(
                icon: Icons.description_outlined,
                tint: p.marked ? Tint.teal : Tint.ink,
                title: p.title,
                meta: '${shortSubject(p.subject)} · ${dayMonth(p.date)}',
                right: p.absent && !p.marked ? 'Absent' : (p.marked ? '${p.score} of ${p.marks}' : (p.date < DateTime.now().millisecondsSinceEpoch ? 'Not marked' : 'Due ${dueWords(p.date)}')),
                rightTint: p.marked ? Tint.teal : Tint.muted,
                onTap: workById(s.db, s.access, p.id) == null ? null : () => openWork(context, p.id),
              ),
            if (before > 0) Item(icon: _earlier ? LucideIcons.chevronUp : LucideIcons.chevronDown, tint: Tint.muted, title: _earlier ? 'Show this term only' : 'Show $before from earlier terms', onTap: () => setState(() => _earlier = !_earlier)),
          ],
        );
      },
    );
  }
}
