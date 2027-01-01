// Children (guardian view): one child at a time. Phone: round avatars to switch child, 2 by 2
// summary tiles, then groups (fees, recent results, more about the child, teachers). Desktop: tabs
// with name and class, 4 tiles, the sections in the main column and teachers in the right rail.
// The single page (guardian-only users, no bar) shows the same through ChildChips and
// ChildSummary. Everything is read from the school's tables on this device.

import '../exams/duties.dart' show childExamRow;
import 'care_family.dart';
import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../ui/kit.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'children_data.dart';
import 'children_kit.dart';
import 'children_pay.dart' as pay;
import 'children_screens.dart';
import 'records.dart' show recordsOfStudent;
import 'transfers.dart';
import '../ui/photo.dart' show StudentPhoto;

/// The child picked in each school (by school id), shared by the chips, the section and Today.
final _picked = <String, ValueNotifier<String?>>{};

ValueNotifier<String?> _pick(SchoolCtx s) => _picked.putIfAbsent(s.id, () => ValueNotifier<String?>(null));

/// The chosen child, to rebuild when it changes.
ValueNotifier<String?> pickedChildOf(SchoolCtx s) => _pick(s);

/// The chosen child, or the first one.
String? pickedChild(SchoolCtx s) {
  final v = _pick(s).value;
  if (v != null && s.access.children.contains(v)) return v;
  final kids = kidsOf(s.db, s);
  return kids.isEmpty ? null : kids.first.id;
}

void pickChild(SchoolCtx s, String student) => _pick(s).value = student;

/// Rebuilds when the chosen child changes.
class _Picked extends StatelessWidget {
  const _Picked({required this.builder});
  final Widget Function(BuildContext context, String? kid) builder;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return ValueListenableBuilder<String?>(valueListenable: _pick(s), builder: (context, _, _) => builder(context, pickedChild(s)));
  }
}

class ChildrenScreen extends StatelessWidget {
  const ChildrenScreen({super.key});
  @override
  Widget build(BuildContext context) => _Picked(
    builder: (context, id) => SchoolWatch<(List<Kid>, KidView?)>(
      tables: kidTables,
      query: (db, s) {
        final kids = kidsOf(db, s);
        final k = kids.where((x) => x.id == id).firstOrNull ?? kids.firstOrNull;
        return (kids, k == null ? null : KidView.load(db, s, k));
      },
      builder: (context, v) {
        final (kids, view) = v;
        final s = School.of(context);
        if (view == null) return const SectionPage(children: [Heading('Children', quiet: true, subtitle: 'No children are linked to you at this school.')]);
        final wide = isWide(context);
        final k = view.kid;
        final parts = view.parts(context, s);
        final top = <Widget>[parts.hero, NeedsAttention(parts.attention), DetailActions(parts.actions), KeyFacts(parts.facts)];
        if (!wide) {
          return SectionPage(
            children: [
              if (kids.length > 1) ...[KidAvatars(kids: kids, selected: k.id, onPick: (x) => pickChild(s, x)), const SizedBox(height: 18)],
              ...top,
              ...parts.main,
              ...parts.rail,
              parts.details,
            ],
          );
        }
        return SectionPage(
          children: [
            if (kids.length > 1) ...[KidTabs(kids: kids, selected: k.id, onPick: (x) => pickChild(s, x)), const SizedBox(height: 20)],
            ...top,
            LayoutBuilder(
              builder: (context, box) {
                final rail = box.maxWidth >= 860;
                if (!rail) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...parts.main, ...parts.rail, parts.details]);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: parts.main),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: box.maxWidth >= 1100 ? 400 : 340,
                      child: railRows(context, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...parts.rail, parts.details])),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    ),
  );
}

/// Everything the child's page shows, read once per change.
class KidView {
  KidView(this.kid, this.term, this.att, this.invoices, this.reports, this.work, this.bands, this.teachers, this.visits, this.conditions, this.week, this.payments);
  final Kid kid;
  final Term? term;
  final Attendance att;
  final List<Invoice> invoices;
  final List<Report> reports;
  final List<Work> work;
  final List<Band> bands;
  final List<Teacher> teachers;
  final List<Visit> visits;
  final List<Condition> conditions;
  final Week week;
  final List<Paid> payments;

  static KidView load(Db db, SchoolCtx s, Kid k) {
    final term = currentTerm(db);
    return KidView(
      k,
      term,
      attendanceOf(db, k, term),
      invoicesOf(db, k),
      reportsOf(db, k),
      resultsOf(db, k),
      bandsOf(db, k),
      teachersOf(db, k, s.me),
      visitsOf(db, k),
      conditionsOf(db, k),
      weekOf(db, k),
      paymentsOf(db, k),
    );
  }

  int get balance => invoices.fold(0, (a, i) => a + i.balance);
  Invoice? get dueNext => (invoices.where((i) => i.balance > 0).toList()..sort((a, b) => a.due.compareTo(b.due))).firstOrNull;

  String get attendanceLine {
    final a = att;
    if (a.absent == 0 && a.late == 0) return term == null ? 'No absences recorded' : 'Every day this term';
    return [if (a.absent > 0) '${a.absent} ${a.absent == 1 ? 'day' : 'days'} absent', if (a.late > 0) '${a.late} late'].join(', ');
  }

  /// "Science now", "Next: Maths at 10:20", or the weekly count.
  String get timetableLine {
    final now = DateTime.now();
    final mins = now.hour * 60 + now.minute;
    final today = week.on(now.weekday);
    final cur = today.where((x) => x.starts <= mins && mins < x.ends).firstOrNull;
    if (cur != null) return '${cur.subject} now';
    final next = today.where((x) => x.starts > mins).firstOrNull;
    if (next != null) return 'Next: ${next.subject} at ${clock(next.starts)}';
    if (week.slots.isEmpty) return 'Not published yet';
    return '${week.slots.length} lessons a week';
  }

  ({List<TileData> tiles, DetailHero hero, List<Attention> attention, List<Tip> actions, List<KeyFact> facts, List<Widget> main, List<Widget> rail, Widget details}) parts(
    BuildContext context,
    SchoolCtx s,
  ) {
    final k = kid;
    final rep = reports.firstOrNull;
    final last = work.firstOrNull;
    final due = dueNext;
    final now = DateTime.now().millisecondsSinceEpoch;
    final tiles = [
      TileData('Attendance', '${att.pct}%', note: attendanceLine, tint: att.absent == 0 && att.late == 0 ? Tint.teal : Tint.muted, onTap: () => openAttendance(context, k.id)),
      TileData(
        'Fees balance',
        s.amount(balance),
        note: due == null ? 'Paid in full' : '${due.due < now ? 'Overdue since' : 'Due'} ${dayMonth(due.due)}',
        tint: balance > 0 ? Tint.red : Tint.teal,
        onTap: () => openFees(context, k.id),
      ),
      rep == null
          ? const TileData('Report card', '—', note: 'Not out yet')
          : TileData(
              rep.title,
              rep.band.isNotEmpty ? rep.band : rep.meanText,
              note: rep.rank == null ? rep.meanText : rep.position,
              tint: Tint.teal,
              onTap: () => openReport(context, k.id),
            ),
      last == null
          ? const TileData('Latest work', '—', note: 'No marks released yet')
          : TileData('Latest work', score(last.score, last.marks), note: last.title, onTap: () => openResult(context, k.id, last.item)),
    ];

    final self = k.id == s.access.self;
    final sick = visits.where((v) => v.open).toList();
    final tr = transferFor(s.db, k.id);
    final today = todayUtc();
    final todayMark = att.marks.where((m) => m.day == today).firstOrNull;
    final overdue = invoices.where((i) => i.balance > 0 && i.due < now).toList();
    final approve = tr != null && tr.open && tr.status == 0 && !self;
    final hero = DetailHero(
      leading: StudentPhoto(student: k.id, name: k.name, size: isWide(context) ? 56 : 72),
      title: k.name,
      subtitle: k.cls,
      closeRoom: false,
    );
    final attention = <Attention>[
      if (sick.isNotEmpty) (text: 'In the sick bay now · ${sick.first.complaint}', tone: Tone.bad),
      if (todayMark != null && isAbsent(todayMark.status))
        (text: todayMark.reason == null || todayMark.reason!.isEmpty ? 'Absent today' : 'Absent today · ${todayMark.reason}', tone: Tone.bad),
      if (todayMark != null && todayMark.status == 1) (text: 'Late today', tone: Tone.wait),
      if (overdue.isNotEmpty) (text: 'Fees overdue · ${s.amount(overdue.fold(0, (a, i) => a + i.balance))} since ${dayMonth(overdue.first.due)}', tone: Tone.bad),
      if (approve) (text: 'A transfer to another school needs your approval', tone: Tone.wait),
    ];
    final actions = <Tip>[
      if (balance > 0)
        Tip(
          icon: Icons.payments_outlined,
          label: 'Pay fees',
          primary: true,
          onPressed: () => openPay(context, invoice: due?.id),
        ),
      if (approve) Tip(icon: Icons.swap_horiz, label: 'Approve transfer', primary: balance <= 0, onPressed: () => openTransfer(context, k.id)),
      Tip(icon: Icons.description_outlined, label: 'Report card', onPressed: () => openReport(context, k.id)),
      Tip(icon: Icons.edit_note, label: 'All results', onPressed: () => openResults(context, k.id)),
      Tip(icon: Icons.calendar_view_week_outlined, label: 'Timetable', onPressed: () => openTimetable(context, k.id)),
    ];
    final facts = [
      KeyFact('Attendance', '${att.pct}%', tone: att.absent == 0 && att.late == 0 ? Tone.ok : null, onTap: () => openAttendance(context, k.id)),
      KeyFact('Fees balance', s.amount(balance), tone: overdue.isNotEmpty ? Tone.bad : (balance > 0 ? Tone.wait : Tone.ok), onTap: () => openFees(context, k.id)),
      rep == null
          ? KeyFact('Report card', 'Not out yet', onTap: () => openReport(context, k.id))
          : KeyFact(rep.title, rep.band.isNotEmpty ? rep.band : rep.meanText, gradeSwatch: rep.band.isNotEmpty ? rep.bandSwatch : null, onTap: () => openReport(context, k.id)),
      last == null
          ? const KeyFact('Latest work', 'None yet')
          : KeyFact('Latest work · ${last.title}', score(last.score, last.marks), onTap: () => openResult(context, k.id, last.item)),
    ];
    final health = Group(
      title: 'Health',
      children: [
        for (final c in conditions.where((c) => c.severity >= 2))
          Item(icon: Icons.warning_amber_rounded, tint: Tint.red, title: c.name, meta: c.notes, onTap: () => openHealth(context, k.id)),
      ],
    );
    final unpaid = invoices.where((i) => i.balance > 0).length;
    final fees = Group(
      title: 'Fees to pay',
      count: unpaid == 0 ? null : unpaid,
      children: [
        for (final i in invoices.where((i) => i.balance > 0))
          Item(
            icon: Icons.account_balance_wallet_outlined,
            tint: i.due < now ? Tint.red : Tint.amber,
            title: i.name,
            meta: '${s.amount(i.balance)} of ${s.amount(i.billed)} left · ${i.due < now ? 'overdue since' : 'due'} ${dayMonth(i.due)}',
            action: 'Pay',
            primary: true,
            onAction: () => openPay(context, invoice: i.id),
            onTap: () => openFees(context, k.id, invoice: i.id),
          ),
      ],
    );
    final results = Group(
      title: 'Recent results',
      count: work.isEmpty ? null : work.length,
      children: [
        for (final (i, w) in work.take(3).indexed)
          Item(
            icon: Icons.description_outlined,
            tint: i == 0 ? Tint.teal : Tint.ink,
            title: w.title,
            meta: '${w.score} of ${w.marks}${bandFor(bands, w.pct).isEmpty ? '' : ' · ${bandFor(bands, w.pct)}'}',
            right: shortDay(w.when),
            rightTint: Tint.muted,
            onTap: () => openResult(context, k.id, w.item),
          ),
      ],
    );
    final paidCount = payments.length;
    final more = Group(
      title: self ? 'More' : 'More about ${k.first}',
      children: [
        Item(icon: Icons.fact_check_outlined, title: 'Attendance', meta: attendanceLine, onTap: () => openAttendance(context, k.id)),
        Item(icon: Icons.calendar_view_week_outlined, title: 'Timetable', meta: timetableLine, onTap: () => openTimetable(context, k.id)),
        ?childExamRow(context, k.id),
        Item(
          icon: Icons.receipt_long_outlined,
          title: 'Fees and receipts',
          meta: [balance > 0 ? '${s.amount(balance)} left' : 'Paid in full', if (paidCount > 0) '$paidCount ${paidCount == 1 ? 'payment' : 'payments'}'].join(' · '),
          onTap: () => openFees(context, k.id),
        ),
        Item(
          icon: Icons.medical_services_outlined,
          title: 'Health',
          meta: conditions.isEmpty && visits.isEmpty
              ? 'Nothing recorded'
              : [
                  if (conditions.isNotEmpty) '${conditions.length} ${conditions.length == 1 ? 'condition' : 'conditions'}',
                  if (visits.isNotEmpty) '${visits.length} ${visits.length == 1 ? 'visit' : 'visits'}',
                ].join(' · '),
          onTap: () => openHealth(context, k.id),
        ),
        Item(icon: Icons.flag_outlined, title: 'Conduct and charges', meta: 'Discipline, damage charges, medicine given', onTap: () => go(context, FamilyCarePage(kid: k.id))),
      ],
    );
    final teachersGroup = Group(title: 'Teachers', top: 22, count: teachers.isEmpty ? null : teachers.length, children: [for (final t in teachers) teacherRow(context, t)]);
    // a student who signs in sees their own move; approving it is their guardians' job
    // waiting for approval is said at the top (with its action); later steps show here
    final moving = tr == null || !tr.open || self || tr.status == 0
        ? null
        : Group(
            title: 'Moving school',
            children: [
              Item(
                icon: Icons.swap_horiz,
                tint: transferTint(tr.status),
                title: tr.status == 3 ? 'Transfer code ready' : (tr.status == 0 ? 'Approve the transfer' : 'Transfer'),
                meta: transferState(tr),
                waiting: tr.waiting,
                action: tr.status == 0 ? 'Approve' : (tr.status == 3 ? 'Code' : null),
                primary: tr.status == 0,
                onTap: () => openTransfer(context, k.id),
              ),
            ],
          );
    final details = Group(
      title: 'Details',
      top: 20,
      children: [
        InfoRow('Class', k.cls.isEmpty ? 'Not in a class' : k.cls),
        if (k.number > 0) InfoRow('Admission number', '${k.number}'),
        if (k.official != null) InfoRow(k.official!.$1, k.official!.$2),
      ],
    );
    return (tiles: tiles, hero: hero, attention: attention, actions: actions, facts: facts, main: [?moving, fees, health, results, more, recordsOfStudent(context, k.id)], rail: [teachersGroup], details: details);
  }
}

/// A teacher with what they teach, and Call.
Widget teacherRow(BuildContext context, Teacher t) => Item(
  icon: Icons.person_outline,
  leading: PersonPhoto(kind: PersonKind.user, id: t.id, name: t.name, size: 36),
  title: t.me ? '${t.name} (you)' : t.name,
  meta: t.what.join(' · '),
  action: t.me || t.phone.isEmpty ? null : 'Call',
  onAction: () => callTeacher(context, t.name, t.phone),
);

/// Pay sheet for an invoice (or the first unpaid one of the user's children).
void openPay(BuildContext context, {String? invoice}) => pay.openPay(context, invoice: invoice);

/// One child's page (guardian view): the Children section, or a page of its own on the single page.
void openChild(BuildContext context, String student) {
  final s = School.of(context);
  pickChild(s, student);
  final single = !s.access.online && !s.access.hasClasses && !s.access.hasOffice;
  if (single) {
    go(context, ChildPage(student: student));
  } else {
    s.openSection('children');
  }
}

/// Approve a transfer for a child.
void openTransfer(BuildContext context, String student) => pay.openTransfer(context, student);

/// The child's own page when there is no Children section (single page).
class ChildPage extends StatelessWidget {
  const ChildPage({super.key, required this.student, this.call = false});
  final String student;

  /// Development: ask to call the first teacher once open.
  final bool call;
  @override
  Widget build(BuildContext context) => SchoolWatch<KidView?>(
    tables: kidTables,
    query: (db, s) {
      final k = kidOf(db, student);
      return k == null ? null : KidView.load(db, s, k);
    },
    builder: (context, v) {
      if (v == null) {
        return const DrillPage(
          title: 'Child',
          children: [Note('This child is no longer linked to you here.', tint: Tint.muted)],
        );
      }
      final p = v.parts(context, School.of(context));
      final t = v.teachers.where((t) => !t.me).firstOrNull;
      return After(
        when: call && t != null,
        run: (c) => callTeacher(c, t!.name, t.phone),
        child: DetailPage(
          kind: v.kid.id == School.of(context).access.self ? 'My work' : 'Child',
          hero: p.hero,
          attention: p.attention,
          actions: p.actions,
          facts: p.facts,
          children: [...p.main, ...p.rail, p.details],
        ),
      );
    },
  );
}

/// Round chips to switch child (single page and Children section on phones).
class ChildChips extends StatelessWidget {
  const ChildChips({super.key});
  @override
  Widget build(BuildContext context) => _Picked(
    builder: (context, id) => SchoolWatch<List<Kid>>(
      tables: const {'students', 'placements', 'streams', 'grades', 'guardians'},
      query: (db, s) => kidsOf(db, s),
      builder: (context, kids) {
        if (kids.isEmpty) return const SizedBox.shrink();
        final s = School.of(context);
        return isWide(context) ? KidTabs(kids: kids, selected: id, onPick: (x) => pickChild(s, x)) : KidAvatars(kids: kids, selected: id, onPick: (x) => pickChild(s, x));
      },
    ),
  );
}

/// The selected child's summary tiles and sections (used by the single page).
class ChildSummary extends StatelessWidget {
  const ChildSummary({super.key});
  @override
  Widget build(BuildContext context) => _Picked(
    builder: (context, id) => SchoolWatch<KidView?>(
      tables: kidTables,
      query: (db, s) {
        final k = id == null ? null : kidOf(db, id);
        return k == null ? null : KidView.load(db, s, k);
      },
      builder: (context, v) {
        if (v == null) return const SizedBox.shrink();
        final p = v.parts(context, School.of(context));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [const SizedBox(height: 22), GroupTitle('${v.kid.first} · ${v.kid.cls}'), const SizedBox(height: 8), Tiles(p.tiles), ...p.main, ...p.rail],
        );
      },
    ),
  );
}

/// START screens for this section (e.g. sunrise/children/report). On phones the context given
/// here sits above the school, so pages are pushed with the school wrapped around them, and keys
/// that open a sheet open the screen it belongs to and the sheet on top.
void dev(BuildContext c, SchoolCtx s, String key) {
  final kid = pickedChild(s);
  if (kid == null) return;
  final k = kidOf(s.db, kid)!;
  void push(Widget page) => Navigator.of(c, rootNavigator: !isWide(c)).push(
    MaterialPageRoute<void>(
      builder: (_) => School(ctx: s, child: page),
    ),
  );
  final page = switch (key) {
    'child' => ChildPage(student: kid),
    'call' => ChildPage(student: kid, call: true),
    'attendance' => AttendancePage(kid: kid),
    'explain' => AttendancePage(kid: kid, explain: true),
    'report' => ReportPage(kid: kid),
    'results' => ResultsPage(kid: kid),
    'result' => resultsOf(s.db, k).isEmpty ? null : ResultPage(kid: kid, item: resultsOf(s.db, k).first.item),
    'timetable' => TimetablePage(kid: kid),
    'fees' => FeesPage(kid: kid),
    'receipt' => FeesPage(kid: kid, receipt: true),
    'optout' => FeesPage(kid: kid, optional: true),
    'pay' => FeesPage(kid: kid, pay: true),
    'health' => HealthPage(kid: kid),
    'condition' => HealthPage(kid: kid, tell: true),
    'transfer' => pay.TransferPage(student: kid),
    _ => null,
  };
  if (page != null) push(page);
}
