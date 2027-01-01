// The child's drill-down screens (guardian view): attendance, report card, results and one
// result question by question, timetable, fees and receipts, health. Phone: full screen with
// tiles and stacked rows, main action fixed at the bottom. Desktop: inside the sidebar layout with
// real tables and a right rail.

import '../analytics/ui/family_page.dart' show openProgress;
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/ids.dart';
import '../online/practice.dart' show TaskPage;
import '../proto/actions.pb.dart';
import '../timetable/tt_data.dart' show TtBook;
import '../timetable/tt_grid.dart' show TtGridBox;
import '../timetable/tt_views.dart' show TtViewKind, studentLayout;
import '../ui/kit.dart';
import '../ui/photo.dart' show ScanView;
import '../ui/scope.dart';
import 'children.dart' show openPay, teacherRow;
import '../exams/report_parts.dart';
import '../exams/types_data.dart' show typeSupplementary;
import 'children_data.dart';
import 'report_pdf.dart';
import 'children_kit.dart';

void openAttendance(BuildContext c, String kid, {bool explain = false}) => go(c, AttendancePage(kid: kid, explain: explain));
void openReport(BuildContext c, String kid, {String? report}) => go(c, ReportPage(kid: kid, report: report));
void openResults(BuildContext c, String kid) => go(c, ResultsPage(kid: kid));
void openResult(BuildContext c, String kid, String item) =>
    go(c, School.of(c).db.first('SELECT 1 FROM tasks WHERE id = ?', [bytesOf(item)]) == null ? ResultPage(kid: kid, item: item) : TaskPage(student: kid, task: item));
void openTimetable(BuildContext c, String kid) => go(c, TimetablePage(kid: kid));
void openFees(BuildContext c, String kid, {String? invoice, bool receipt = false, bool optional = false}) =>
    go(c, FeesPage(kid: kid, invoice: invoice, receipt: receipt, optional: optional));
void openHealth(BuildContext c, String kid, {bool tell = false}) => go(c, HealthPage(kid: kid, tell: tell));

/// Runs `f` once after the first frame (used by START keys that open a sheet on a screen).
class After extends StatefulWidget {
  const After({super.key, required this.when, required this.run, required this.child});
  final bool when;
  final void Function(BuildContext) run;
  final Widget child;
  @override
  State<After> createState() => _AfterState();
}

class _AfterState extends State<After> {
  @override
  void initState() {
    super.initState();
    if (widget.when) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.run(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Widget _gone() => const DrillPage(
  title: 'Child',
  children: [
    SizedBox(height: 12),
    Note('This child is no longer linked to you here.', tint: Tint.muted),
  ],
);

// ---------- attendance ----------

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key, required this.kid, this.explain = false});
  final String kid;
  final bool explain;
  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, Attendance, Term?, Set<String>)?>(
    tables: const {'attendance', 'terms', 'students', 'placements', 'changes'},
    query: (db, s) {
      final k = kidOf(db, widget.kid);
      if (k == null) return null;
      final t = currentTerm(db);
      return (k, attendanceOf(db, k, t), t, pendingWhats(db));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, a, term, pending) = v;
      final s = School.of(context);
      final canExplain = s.access.can('attendance', 'reason', [(scope: 4, object: k.id)]);
      final absent = a.marks.where((m) => isAbsent(m.status)).toList();
      final late = a.marks.where((m) => m.status == 1).toList();
      final firstLate = late.where((m) => (m.reason ?? '').isEmpty).firstOrNull;
      final rows = [
        for (final m in a.marks)
          Item(
            icon: isAbsent(m.status) ? Icons.event_busy_outlined : Icons.schedule,
            tint: isAbsent(m.status) ? Tint.red : Tint.amber,
            title: '${longDay(m.day, utc: true)} · ${absentWords[m.status.clamp(0, 4)].toLowerCase()}',
            meta: (m.reason ?? '').isEmpty ? 'Reason not given' : m.reason,
            waiting: pending.contains(_explainWhat(k, m)),
            action: m.status == 1 && (m.reason ?? '').isEmpty && canExplain ? 'Explain' : null,
            onAction: () => _explain(context, k, m),
          ),
      ];
      return After(
        when: widget.explain && firstLate != null,
        run: (c) => _explain(c, k, firstLate!),
        child: DetailPage(
          kind: 'Attendance',
          hero: DetailHero(
            leading: const HeroIcon(Icons.fact_check_outlined),
            title: k.name,
            subtitle: [k.cls, ?term?.name].where((x) => x.isNotEmpty).join(' · '),
            closeRoom: false,
          ),
          attention: [if (firstLate != null && canExplain) (text: 'Late on ${dayMonth(firstLate.day, utc: true)} with no reason given', tone: Tone.wait)],
          actions: [if (firstLate != null && canExplain) Tip(icon: Icons.schedule, label: 'Explain', primary: true, onPressed: () => _explain(context, k, firstLate))],
          facts: [
            KeyFact('Present', '${a.pct}%', tone: Tone.ok),
            KeyFact('Absent', absent.isEmpty ? 'None' : '${absent.length} ${absent.length == 1 ? 'day' : 'days'}', tone: absent.isEmpty ? null : Tone.wait),
            KeyFact('Late', late.isEmpty ? 'None' : '${late.length} ${late.length == 1 ? 'time' : 'times'}', tone: late.isEmpty ? null : Tone.wait),
            KeyFact('School days so far', '${a.days}'),
          ],
          children: [
            Group(title: 'Absences and late days', count: rows.isEmpty ? null : rows.length, empty: 'None this term.', children: rows),
            const SizedBox(height: 20),
            MonthCalendar(month: _month, marks: a.marks, from: term?.starts ?? 0, onMonth: (d) => setState(() => _month = DateTime(_month.year, _month.month + d))),
            const SizedBox(height: 14),
            const Note('Days with no mark mean present. The school only records who was late or absent.', tint: Tint.muted),
          ],
        ),
      );
    },
  );
}

String _explainWhat(Kid k, Mark m) => 'Explained ${k.first}\'s late arrival on ${longDay(m.day, utc: true)}';

const _lateReasons = [('Transport', 'Bus or traffic delay'), ('Medical', 'Clinic or hospital visit'), ('Family reason', 'The class teacher may call you')];

void _explain(BuildContext context, Kid k, Mark m) {
  final s = School.of(context);
  var pick = 0;
  openSheet<void>(
    context,
    title: 'Explain the late arrival',
    action: 'Send',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Line('Day', '${longDay(m.day, utc: true)} · ${k.first} was late'),
          const SizedBox(height: 10),
          const GroupTitle('Reason'),
          const SizedBox(height: 8),
          for (final (i, r) in _lateReasons.indexed) Choice(title: r.$1, meta: r.$2, on: pick == i, onTap: () => set(() => pick = i)),
        ],
      ),
    ),
    onAction: (c) async {
      final reason = _lateReasons[pick].$1;
      s.sync.act(
        'attendance',
        'reason',
        AttendanceReason(student: k.bytes, day: Int64(m.day), reason: reason),
        what: _explainWhat(k, m),
        local: (l) => l.put('attendance', {'student': k.bytes, 'day': m.day, 'reason': reason, 'updated': DateTime.now().millisecondsSinceEpoch}),
      );
      done('Sent to the class teacher.', offline: !s.sync.online);
      return;
    },
  );
}

// ---------- report card ----------

class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.kid, this.report});
  final String kid;
  final String? report;

  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, List<Report>, List<ReportLine>, Attendance, List<Teacher>, List<CardPart>, String?)?>(
    tables: const {'reports', 'lines', 'bands', 'exams', 'subjects', 'users', 'attendance', 'terms', 'relations', 'allocations', 'exam_marks'},
    query: (db, s) {
      final k = kidOf(db, kid);
      if (k == null) return null;
      final reps = reportsOf(db, k);
      final r = reps.where((x) => x.id == report).firstOrNull ?? reps.firstOrNull;
      final lines = r == null ? <ReportLine>[] : linesOf(db, r.id);
      final parts = r?.exam == null ? <CardPart>[] : cardParts(db, exam: r!.exam!, student: r.student ?? k.id, type: r.type, subjects: [for (final l in lines) (l.subjectId, l.subject)]);
      return (k, reps, lines, attendanceOf(db, k, currentTerm(db)), teachersOf(db, k, s.me), parts, r?.exam == null ? null : cardIntro(db, exam: r!.exam!, type: r.type));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, reps, lines, att, teachers, parts, intro) = v;
      final r = reps.where((x) => x.id == report).firstOrNull ?? reps.firstOrNull;
      if (r == null) {
        return DrillPage(
          title: 'Report card',
          subtitle: '${k.name} · ${k.cls}',
          children: const [
            SizedBox(height: 14),
            Note('No report is out yet. You are told as soon as the school publishes one.', tint: Tint.muted),
          ],
        );
      }
      final classTeacher = teachers.where((t) => t.what.any((w) => w.toLowerCase().contains('class'))).firstOrNull;
      String pct(int? x) => r.score(x);
      final ranked = r.rank != null;
      return DetailPage(
        kind: 'Report card',
        hero: DetailHero(
          leading: const HeroIcon(Icons.description_outlined),
          title: r.title,
          subtitle: [?cardTypeName(r.type), k.name, k.cls].join(' · '),
          lines: [if (intro != null) Text(intro, style: Ex.text(size: 13, color: kMuted), textAlign: isWide(context) ? TextAlign.start : TextAlign.center)],
          closeRoom: false,
        ),
        actions: [
          Tip(icon: LucideIcons.chartLine, label: 'Progress', onPressed: () => openProgress(context, k.id)),
          Tip(
            icon: Icons.download_outlined,
            label: 'PDF',
            primary: true,
            onPressed: () => saveReportPdf(school: School.of(context).name, kid: k, r: r, lines: lines, att: att, classTeacher: classTeacher?.name, kindName: cardTypeName(r.type), intro: intro, parts: parts),
          ),
        ],
        facts: [
          KeyFact('Mean', r.meanText, tone: Tone.ok),
          KeyFact('Grade', r.band.isEmpty ? '—' : r.band, gradeSwatch: r.band.isEmpty ? null : r.bandSwatch),
          KeyFact(ranked ? 'Position in ${k.cls}' : 'Position', ranked ? '${r.rank} of ${r.cohort ?? '—'}' : 'Not ranked'),
          KeyFact('Attendance', '${att.pct}%', tone: att.absent == 0 ? Tone.ok : null),
        ],
        details: [if (r.term.isNotEmpty) ('Term', r.term), if (r.published != null) ('Out on', dMon(r.published!)), ('Days absent', '${att.absent}')],
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: TableCard(
              title: 'Subjects',
              cols: const [Col('Subject', 3), Col('Score', 1), Col('Grade', 1), Col('Teacher comment', 6)],
              rows: [
                for (final l in lines) [l.subject, pct(l.score), l.band, l.comment],
              ],
              gradeCol: 2,
              swatches: [for (final l in lines) l.swatch],
              empty: 'The subject lines are not out yet.',
            ),
          ),
          if (parts.isNotEmpty)
            Group(
              title: r.type == typeSupplementary ? 'The two marks' : 'How the marks were worked out',
              count: parts.length,
              children: [
                for (final p in parts) Item(icon: Icons.menu_book_outlined, tint: Tint.muted, title: p.subject, meta: p.lines.join('\n')),
              ],
            ),
          Group(
            title: 'Comments',
            children: [
              if ((r.comment ?? '').isNotEmpty)
                Item(icon: Icons.person_outline, title: classTeacher == null ? 'Class teacher' : 'Class teacher · ${classTeacher.name}', meta: r.comment),
              if ((r.remark ?? '').isNotEmpty) Item(icon: Icons.person_outline, title: 'Head teacher', meta: r.remark),
            ],
          ),
          if (reps.length > 1)
            Group(
              title: 'Other reports',
              count: reps.length - 1,
              children: [
                for (final o in reps.where((x) => x.id != r.id))
                  Item(
                    icon: Icons.description_outlined,
                    title: o.title,
                    meta: [o.term, if (o.band.isNotEmpty) o.band, if (o.rank != null) o.position].join(' · '),
                    onTap: () => openReport(context, k.id, report: o.id),
                  ),
              ],
            ),
          const SizedBox(height: 14),
          const Note('This report stays live. If a mark is corrected, the mean and position update and you are told.', tint: Tint.muted),
        ],
      );
    },
  );
}

// ---------- results ----------

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key, required this.kid});
  final String kid;
  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, List<Work>, List<Band>, Term?)?>(
    tables: const {'results', 'assessments', 'homeworks', 'papers', 'exams', 'subjects', 'bands', 'terms'},
    query: (db, s) {
      final k = kidOf(db, kid);
      return k == null ? null : (k, resultsOf(db, k), bandsOf(db, k), currentTerm(db));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, work, bands, term) = v;
      final avg = work.isEmpty ? 0 : (work.fold<int>(0, (a, w) => a + w.pct) / work.length).round();
      return DrillPage(
        title: 'Results',
        subtitle: [k.first, ?term?.name].join(' · '),
        rail: railOf(context, [
          if (work.isNotEmpty) ...[
            Group(
              title: 'Overall',
              top: isWide(context) ? 0 : 22,
              children: [
                Item(
                  icon: Icons.insights_outlined,
                  tint: Tint.teal,
                  title: 'Average $avg%',
                  meta: '${work.length} ${work.length == 1 ? 'piece' : 'pieces'} of marked work${bandFor(bands, avg).isEmpty ? '' : ' · ${bandFor(bands, avg)}'}',
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          const Note('Only work the teacher has released to guardians shows here. Tap one to see each question.', tint: Tint.muted),
        ]),
        children: [
          TableCard(
            title: 'All work',
            cols: const [Col('Work', 5), Col('Subject', 4), Col('Date', 2), Col('Score', 2), Col('Grade', 2)],
            rows: [
              for (final w in work) [w.title, w.subject, dMon(w.when), score(w.score, w.marks), bandFor(bands, w.pct)],
            ],
            onTap: (i) => openResult(context, k.id, work[i].item),
            empty: 'No marks released yet.',
          ),
        ],
      );
    },
  );
}

class ResultPage extends StatelessWidget {
  const ResultPage({super.key, required this.kid, required this.item});
  final String kid;
  final String item;
  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, Work?, List<Answer>, List<Band>, List<String>)?>(
    tables: const {'results', 'answers', 'sheets', 'assessments', 'homeworks', 'papers', 'bands'},
    query: (db, s) {
      final k = kidOf(db, kid);
      if (k == null) return null;
      return (k, resultsOf(db, k).where((w) => w.item == item).firstOrNull, answersOf(db, k, item), bandsOf(db, k), pagesOf(db, k, item));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, w, answers, bands, pages) = v;
      if (w == null) {
        return const DrillPage(
          title: 'Result',
          children: [
            SizedBox(height: 14),
            Note('This result is no longer shared.', tint: Tint.muted),
          ],
        );
      }
      final band = bandFor(bands, w.pct);
      final wrong = answers.where((a) => a.score == 0 && a.marks > 0).length;
      return DetailPage(
        kind: 'Result',
        hero: DetailHero(
          leading: HeroIcon(Icons.description_outlined, tone: w.pct >= 50 ? Tone.ok : Tone.wait),
          title: w.title,
          subtitle: [k.first, w.subject].where((x) => x.isNotEmpty).join(' · '),
          closeRoom: false,
        ),
        facts: [
          KeyFact('Score', score(w.score, w.marks), tone: w.pct >= 50 ? Tone.ok : Tone.wait),
          KeyFact('Grade', band.isEmpty ? '${w.pct}%' : band),
          if (answers.isNotEmpty) ...[KeyFact('Questions', '${answers.length}'), KeyFact('No marks', '$wrong', tone: wrong > 0 ? Tone.bad : Tone.ok)],
        ],
        details: [('Marked', dayMonth(w.when)), ('Percent', '${w.pct}%')],
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: TableCard(
              title: 'Question by question',
              icon: Icons.check_circle_outline,
              cols: const [Col('Question', 2), Col('Marks', 2), Col('Feedback', 8)],
              rows: [
                for (final (i, a) in answers.indexed) [isWide(context) ? '${i + 1}' : 'Question ${i + 1}', score(a.score, a.marks), a.feedback],
              ],
              tints: [
                for (final a in answers)
                  a.score >= a.marks
                      ? Tint.teal
                      : a.score == 0
                      ? Tint.red
                      : Tint.amber,
              ],
              empty: 'The teacher gave one mark for the whole piece of work.',
            ),
          ),
          if (w.scan)
            Group(
              title: 'Scanned paper',
              count: pages.isEmpty ? null : pages.length,
              children: [
                for (final (i, p) in (pages.isEmpty ? [?w.scanId] : pages).indexed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                    child: ScanView(scan: p, title: pages.length > 1 ? 'Page ${i + 1} of ${pages.length}' : 'Scanned paper'),
                  ),
                const Item(icon: Icons.document_scanner_outlined, title: 'The marked paper', meta: 'Tap a page to zoom'),
              ],
            ),
          const SizedBox(height: 14),
          const Note('Marks and feedback come from the teacher. Call them from the child\'s page if something looks wrong.', tint: Tint.teal),
        ],
      );
    },
  );
}

// ---------- timetable ----------

/// The child's week as everywhere else: times along the top, days down the left. The published timetable of the term that is on now, or
/// of the latest one.
Widget _childWeek(SchoolCtx s, Kid k) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final id = s.db.value(
    '''SELECT t.id FROM timetables t LEFT JOIN terms tm ON tm.id = t.term
       WHERE t.status = 1 AND EXISTS (SELECT 1 FROM slots sl JOIN allocations a ON a.id = sl.allocation WHERE sl.timetable = t.id AND a.stream = ?)
       ORDER BY (coalesce(tm.starts, 0) <= ? AND coalesce(tm.ends, 0) >= ?) DESC, tm.starts DESC LIMIT 1''',
    [bytesOf(k.stream!), now, now],
  );
  if (id == null) return const SizedBox.shrink();
  final book = TtBook.load(s.db, hexOf(id), weekdays: teachingWeekdays(readDays(s.db)), student: k.id);
  return TtGridBox(book: book, layout: studentLayout(book, k.stream!), kind: TtViewKind.grades);
}

class TimetablePage extends StatelessWidget {
  const TimetablePage({super.key, required this.kid});
  final String kid;
  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, Week, List<Teacher>)?>(
    tables: const {'slots', 'periods', 'timetables', 'allocations', 'subjects', 'users', 'relations', 'takes', 'joints', 'joint_members', 'joint_students', 'terms'},
    query: (db, s) {
      final k = kidOf(db, kid);
      return k == null ? null : (k, weekOf(db, k), teachersOf(db, k, s.me));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, week, teachers) = v;
      final wide = isWide(context);
      final now = DateTime.now();
      final mins = now.hour * 60 + now.minute;
      final wd = now.weekday;
      final sub = [k.cls, if (week.name.isNotEmpty) week.name].join(' · ');
      if (week.slots.isEmpty) {
        return DrillPage(
          title: 'Timetable',
          subtitle: sub,
          children: [
            const SizedBox(height: 14),
            Note('The school has not published a timetable for ${k.cls} yet.', tint: Tint.muted),
          ],
        );
      }
      Item lesson(Slot l, bool today) {
        final cur = today && l.starts <= mins && mins < l.ends;
        final past = today && l.ends <= mins;
        return Item(
          icon: Icons.schedule,
          tint: cur
              ? Tint.teal
              : past
              ? Tint.muted
              : Tint.ink,
          title: l.subject,
          meta: [clock(l.starts), if (l.teacher.isNotEmpty) l.teacher, ?l.room].join(' · '),
          right: cur
              ? 'Now'
              : past
              ? 'Done'
              : null,
          rightTint: cur ? Tint.teal : Tint.muted,
        );
      }

      final schoolDay = teachesOn(wd);
      final next = nextSchoolDay(DateTime.now()).weekday;
      final showDay = schoolDay ? wd : next;
      final todayList = Group(
        title: schoolDay ? 'Today · ${weekdays[wd - 1]}' : 'Next school day · ${weekdays[next - 1]}',
        empty: 'No lessons on this day.',
        children: [for (final l in week.on(showDay)) lesson(l, schoolDay)],
      );
      final others = Group(
        title: 'Other days',
        children: [
          for (final d in teachingWeekdays())
            if (d != showDay) Item(icon: Icons.calendar_today_outlined, title: weekdays[d - 1], meta: week.on(d).map((x) => x.subject).join(', ')),
        ],
      );
      if (!wide) return DrillPage(title: 'Timetable', subtitle: sub, children: [todayList, others]);
      return DrillPage(
        title: 'Timetable',
        subtitle: sub,
        rail: railOf(context, [
          Group(title: 'Teachers', top: 0, children: [for (final t in teachers) teacherRow(context, t)]),
        ]),
        children: [const SizedBox(height: 14), _childWeek(School.of(context), k)],
      );
    },
  );
}

// ---------- fees ----------

class FeesPage extends StatelessWidget {
  const FeesPage({super.key, required this.kid, this.invoice, this.receipt = false, this.optional = false, this.pay = false});
  final String kid;
  final String? invoice;
  final bool receipt;
  final bool optional;

  /// Development: open the pay sheet once open.
  final bool pay;

  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, List<Invoice>, List<Line2>, List<Paid>, List<Optional>, Set<String>)?>(
    tables: const {'invoices', 'items', 'settlements', 'payments', 'fees', 'choices', 'structures', 'changes'},
    query: (db, s) {
      final k = kidOf(db, kid);
      if (k == null) return null;
      final invs = invoicesOf(db, k);
      final inv = invs.where((i) => i.id == invoice).firstOrNull ?? invs.where((i) => i.balance > 0).firstOrNull ?? invs.firstOrNull;
      return (k, invs, inv == null ? <Line2>[] : itemsOf(db, inv.id), paymentsOf(db, k), inv == null ? <Optional>[] : optionalsOf(db, k, inv), pendingWhats(db));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, invs, items, paid, opts, pending) = v;
      final s = School.of(context);
      final inv = invs.where((i) => i.id == invoice).firstOrNull ?? invs.where((i) => i.balance > 0).firstOrNull ?? invs.firstOrNull;
      if (inv == null) {
        return DrillPage(
          title: 'Fees and receipts',
          subtitle: k.first,
          children: const [
            SizedBox(height: 14),
            Note('No invoices yet for this child.', tint: Tint.muted),
          ],
        );
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final optFees = {for (final o in opts) o.fee};
      final mine = paid.where((p) => p.invoice == null || p.invoice == inv.number).toList();
      final canIn = s.access.can('choices', 'in', [(scope: 4, object: k.id)]);
      final canOut = s.access.can('choices', 'out', [(scope: 4, object: k.id)]);
      final overdue = inv.balance > 0 && inv.due < now;
      return After(
        when: receipt && mine.isNotEmpty || optional && opts.isNotEmpty || pay && inv.balance > 0,
        run: (c) => receipt
            ? _receipt(c, k, mine.first)
            : optional
            ? _opt(c, k, opts.first)
            : openPay(c, invoice: inv.id),
        child: DetailPage(
          kind: 'Fees',
          hero: DetailHero(
            leading: HeroIcon(Icons.receipt_long_outlined, tone: inv.balance == 0 ? Tone.ok : (overdue ? Tone.bad : Tone.wait)),
            title: inv.name,
            subtitle: '${k.name} · invoice ${inv.number}',
            closeRoom: false,
          ),
          attention: [if (overdue) (text: '${s.amount(inv.balance)} overdue since ${dayMonth(inv.due)}', tone: Tone.bad)],
          actions: [
            if (inv.balance > 0)
              Tip(
                icon: Icons.payments_outlined,
                label: 'Pay',
                primary: true,
                onPressed: () => openPay(context, invoice: inv.id),
              ),
            if (mine.isNotEmpty) Tip(icon: Icons.receipt_outlined, label: 'Receipt', onPressed: () => _receipt(context, k, mine.first)),
          ],
          facts: [
            KeyFact('Balance', s.amount(inv.balance), tone: inv.balance == 0 ? Tone.ok : (overdue ? Tone.bad : Tone.wait)),
            KeyFact(inv.balance == 0 ? 'Paid in full' : (overdue ? 'Was due' : 'Due'), inv.balance == 0 ? s.amount(inv.paid) : dayMonth(inv.due)),
            KeyFact('Billed', s.amount(inv.billed)),
            KeyFact('Paid', s.amount(inv.paid), tone: Tone.ok),
          ],
          details: [('Invoice number', '${inv.number}'), if (inv.waived > 0) ('Waiver', s.amount(inv.waived)), ('Payments', '${mine.length}')],
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: TableCard(
                title: 'Payments',
                icon: Icons.payments_outlined,
                cols: const [Col('Date', 2), Col('Method', 2), Col('Reference', 3), Col('Amount', 2, true)],
                rows: [
                  for (final p in mine) [dMon(p.paid), p.how, p.reference, s.amount(p.amount)],
                ],
                tints: [for (final _ in mine) Tint.teal],
                onTap: (i) => _receipt(context, k, mine[i]),
                empty: 'No payments yet.',
              ),
            ),
            TableCard(
              title: 'What you are paying for',
              icon: Icons.receipt_outlined,
              cols: const [Col('Item', 3), Col('Amount', 1, true)],
              rows: [
                for (final i in items) [optFees.contains(i.fee) ? '${i.name} (you chose this)' : i.name, s.amount(i.amount)],
                if (inv.waived > 0) ['Waiver', '− ${s.amount(inv.waived)}'],
              ],
            ),
            Group(
              title: 'Optional items',
              count: opts.isEmpty ? null : opts.length,
              children: [
                for (final o in opts)
                  Item(
                    icon: Icons.directions_bus_outlined,
                    title: o.name,
                    meta: '${s.amount(o.amount)} a term · ${o.chosen ? 'you opted in' : 'not taken'}',
                    waiting: pending.contains(_optWhat(k, o, !o.chosen)) || pending.contains(_optWhat(k, o, o.chosen)),
                    action: o.chosen ? (canOut ? 'Leave' : null) : (canIn ? 'Join' : null),
                    onAction: () => _opt(context, k, o),
                  ),
              ],
            ),
            if (invs.length > 1)
              Group(
                title: 'Other invoices',
                count: invs.length - 1,
                children: [
                  for (final o in invs.where((x) => x.id != inv.id))
                    Item(
                      icon: Icons.receipt_long_outlined,
                      title: o.name,
                      meta: 'Invoice ${o.number} · ${o.balance > 0 ? '${s.amount(o.balance)} left' : 'paid in full'}',
                      onTap: () => openFees(context, k.id, invoice: o.id),
                    ),
                ],
              ),
            const SizedBox(height: 14),
            const Note('Receipts show here by themselves once the school receives a payment, whichever way you pay.', tint: Tint.muted),
          ],
        ),
      );
    },
  );
}

void _receipt(BuildContext context, Kid k, Paid p) {
  final s = School.of(context);
  openSheet<void>(
    context,
    title: 'Receipt',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Line('Amount', s.amount(p.amount)),
        Line('For', '${k.name} · ${k.cls}'),
        Line('Paid', dateTime(p.paid)),
        Line('How', p.how),
        if (p.reference.isNotEmpty) Line('Reference', p.reference),
        if (p.payer.isNotEmpty) Line('From', p.payer),
        if (p.invoice != null) Line('Invoice', '${p.invoice}'),
      ],
    ),
  );
}

String _optWhat(Kid k, Optional o, bool join) => '${join ? 'Opted in to' : 'Opted out of'} ${o.name.toLowerCase()} for ${k.first}';

Future<void> _opt(BuildContext context, Kid k, Optional o) async {
  final s = School.of(context);
  final join = !o.chosen;
  final name = o.name.toLowerCase();
  final ok = await confirm(
    context,
    title: join ? 'Add $name for ${k.first}?' : 'Stop $name for ${k.first}?',
    body: join
        ? '${s.amount(o.amount)} a term. The school adds it to ${k.first}\'s invoice.'
        : '${k.first} stays on $name until the end of this term. The next invoice will not charge for it.',
    yes: join ? 'Join' : 'Leave',
  );
  if (!ok) return;
  final fee = bytesOf(o.fee);
  if (join) {
    s.sync.act(
      'choices',
      'in',
      ChoicesIn(student: k.bytes, fee: fee),
      what: _optWhat(k, o, true),
      local: (l) => l.put('choices', {'student': k.bytes, 'fee': fee, 'created': DateTime.now().millisecondsSinceEpoch}),
    );
  } else {
    s.sync.act(
      'choices',
      'out',
      ChoicesOut(student: k.bytes, fee: fee),
      what: _optWhat(k, o, false),
      local: (l) => l.remove('choices', {'student': k.bytes, 'fee': fee}),
    );
  }
  done(join ? '${o.name} added for ${k.first}.' : '${o.name} stopped for ${k.first}.', offline: !s.sync.online);
}

// ---------- health ----------

class HealthPage extends StatelessWidget {
  const HealthPage({super.key, required this.kid, this.tell = false});
  final String kid;
  final bool tell;
  @override
  Widget build(BuildContext context) => SchoolWatch<(Kid, List<Condition>, List<Visit>)?>(
    tables: const {'conditions', 'visits'},
    query: (db, s) {
      final k = kidOf(db, kid);
      return k == null ? null : (k, conditionsOf(db, k), visitsOf(db, k));
    },
    builder: (context, v) {
      if (v == null) return _gone();
      final (k, conds, visits) = v;
      final s = School.of(context);
      final canTell = s.access.can('conditions', 'add', [(scope: 4, object: k.id)]);
      const sev = ['Mild', 'Moderate', 'Critical'];
      final open = visits.where((x) => x.open).toList();
      final critical = conds.where((c) => c.severity >= 2).length;
      return After(
        when: tell && canTell,
        run: (c) => _tell(c, k),
        child: DetailPage(
          kind: 'Health',
          hero: DetailHero(
            leading: HeroIcon(Icons.medical_services_outlined, tone: open.isNotEmpty || critical > 0 ? Tone.bad : Tone.ok),
            title: k.name,
            subtitle: k.cls,
            closeRoom: false,
          ),
          attention: [for (final x in open) (text: 'In the sick bay now · ${x.complaint}', tone: Tone.bad)],
          actions: [if (canTell) Tip(icon: Icons.add, label: 'Report', primary: true, onPressed: () => _tell(context, k))],
          facts: [
            KeyFact('Conditions', '${conds.length}', tone: critical > 0 ? Tone.bad : null),
            KeyFact('Sick-bay visits', '${visits.length}'),
          ],
          children: [
            Group(
              title: 'Conditions',
              count: conds.isEmpty ? null : conds.length,
              empty: 'No conditions recorded.',
              children: [
                for (final c in conds)
                  Item(
                    icon: Icons.warning_amber_rounded,
                    tint: c.severity >= 2 ? Tint.red : Tint.amber,
                    title: c.name,
                    tag: sev[c.severity.clamp(0, 2)],
                    tagTint: c.severity >= 2 ? Tint.red : Tint.muted,
                    meta: [if (c.notes.isNotEmpty) c.notes, 'added on ${dayMonth(c.created)}'].join(' · '),
                  ),
              ],
            ),
            Group(
              title: 'Sick-bay visits',
              count: visits.isEmpty ? null : visits.length,
              empty: 'No visits to the sick bay.',
              children: [
                for (final x in visits)
                  Item(
                    icon: Icons.medical_services_outlined,
                    tint: x.open ? Tint.red : Tint.muted,
                    title: shortDay(x.time) == 'Today' ? 'Today' : longDay(x.time),
                    meta: [
                      x.complaint,
                      if (x.treatment.isNotEmpty) x.treatment.toLowerCase(),
                      x.open ? 'in the sick bay now' : '${outcomeWords(x.outcome)} at ${time(x.time)}',
                      if (x.notified != null) 'you were told',
                    ].join(' · '),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Note('Only you, the nurse and the head see all of this. Teachers only see conditions marked critical, for emergencies.', tint: Tint.muted),
          ],
        ),
      );
    },
  );
}

void _tell(BuildContext context, Kid k) {
  final s = School.of(context);
  final name = TextEditingController();
  final notes = TextEditingController();
  openSheet<void>(
    context,
    title: 'Tell the school about a condition',
    action: 'Send',
    builder: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('For ${k.name}. The nurse sees it at once; teachers only see it if the nurse marks it critical.', style: Ex.text(size: 14, color: kMuted, height: 1.45)),
        const SizedBox(height: 14),
        ExTextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Condition', hintText: 'For example: peanut allergy, asthma'),
        ),
        const SizedBox(height: 12),
        ExTextField(
          controller: notes,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'What the school should know', hintText: 'Medicine, what to do in an emergency'),
        ),
      ],
    ),
    onAction: (c) async {
      final n = name.text.trim();
      if (n.isEmpty) {
        toast('Write the condition first.');
        return;
      }
      final id = newId();
      final at = DateTime.now().millisecondsSinceEpoch;
      s.sync.act(
        'conditions',
        'add',
        ConditionsAdd(id: id, student: k.bytes, kind: Int64(0), name: n, severity: Int64(0), notes: notes.text.trim()),
        what: 'Told the school about ${k.first}\'s $n',
        local: (l) =>
            l.put('conditions', {'id': id, 'student': k.bytes, 'kind': 0, 'name': n, 'severity': 0, 'notes': notes.text.trim(), 'staff': s.meBytes, 'created': at, 'updated': at}),
      );
      done('Sent to the school nurse.', offline: !s.sync.online);
      return;
    },
  );
}
