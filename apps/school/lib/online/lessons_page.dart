// "Lessons" in the online school: what a student (or a parent, per child) and a teacher each need.
// Student: coming lessons, subjects with the class found for each, free times. Teacher: classes
// offered to them, coming lessons, subjects they can teach, free times.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/access.dart' show Scope;
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/children.dart' show ChildChips, openPay, pickedChild, pickedChildOf;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'class_page.dart';
import 'classroom_page.dart';
import 'free_times.dart';
import 'join_page.dart' show signUp;
import 'online_data.dart';
import 'pay.dart';
import 'practice.dart';
import 'recorded.dart';
import 'times.dart';

class LessonsPage extends StatefulWidget {
  const LessonsPage({super.key});
  @override
  State<LessonsPage> createState() => _LessonsPageState();
}

class _LessonsPageState extends State<LessonsPage> {
  /// For someone who both teaches here and has a child (or is a student) here.
  bool? _teaching;

  /// The door to a lesson opens by the clock, not by a change in the school.
  late final Timer _clock = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  @override
  void initState() {
    super.initState();
    _clock;
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SchoolWatch<bool>(
    tables: const {'teachers', 'guardians', 'students'},
    query: (db, s) => s.access.teacher,
    builder: (context, teaches) {
      final s = School.of(context), learns = s.access.hasChildren;
      final teaching = teaches && (!learns || (_teaching ?? true));
      final tabs = teaches && learns
          ? Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Segments<bool>(items: const [(true, 'Teaching'), (false, 'Learning')], value: teaching, onChanged: (v) => setState(() => _teaching = v)),
            )
          : null;
      if (teaching) return _Teacher(top: tabs);
      if (!learns)
        return const SectionPage(
          children: [
            Heading('Lessons', quiet: true),
            Group(title: '', empty: 'No lessons for you here yet.', children: []),
          ],
        );
      return ListenableBuilder(
        listenable: pickedChildOf(s),
        builder: (context, _) => _Learner(top: tabs),
      );
    },
  );
}

// ---------- a student ----------

class _Learner extends StatelessWidget {
  const _Learner({this.top});
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final student = pickedChild(s) ?? s.access.children.first;
    return SchoolWatch<({String name, List<Taking> subjects, List<Lesson> lessons, List<Span> free, List<(Recorded, Subject)> again})>(
      tables: onlineTables,
      query: (db, s) => (
        name: (db.value('SELECT name FROM students WHERE id = ?', [bytesOf(student)]) as String?) ?? '',
        subjects: takingOf(db, student),
        lessons: studentLessons(db, student, limit: 6),
        free: spansOf(db, bytesOf(student)),
        again: recordedHere(s, student: student),
      ),
      builder: (context, v) {
        final me = student == s.access.self;
        final can = s.access.can('enrolments', 'join', [(scope: Scope.student, object: student)]);
        final canTimes = s.access.can('hours', 'set', [(scope: Scope.student, object: student)]);
        void add() => takeSubject(context, student: student, name: v.name, needTimes: v.free.isEmpty);
        final doorOpen = v.lessons.any((l) => l.open());
        final times = Group(
          title: 'Free times',
          children: [
            Item(
              icon: Icons.schedule,
              tint: v.free.isEmpty ? Tint.amber : Tint.ink,
              title: v.free.isEmpty ? 'No free times yet' : spansWords(v.free),
              meta: v.free.isEmpty ? 'A class can only be found inside them' : null,
              action: v.free.isEmpty && canTimes ? 'Add' : null,
              primary: true,
              onTap: canTimes ? () => go(context, FreeTimesPage(student: student, name: v.name)) : null,
            ),
          ],
        );
        return SectionPage(
          fab: can ? AddFab(tooltip: 'Take a subject', onPressed: add, make: Make('enrolments', context: {'student': student})) : null,
          rail: [if (v.subjects.isNotEmpty && v.free.isNotEmpty) times],
          children: [
            Heading(
              'Lessons',
              quiet: true,
              trailing: can && isWide(context)
                  ? MakeAnchor(
                      make: Make('enrolments', context: {'student': student}),
                      onManual: add,
                      manualTip: 'Take a subject',
                      builder: (c, press) => FilledButton.icon(onPressed: press, icon: const Icon(Icons.add, size: 18), label: const Text('Enrol')),
                    )
                  : null,
            ),
            ?top,
            if (!s.access.studentOnly)
              Row(
                children: [
                  const Expanded(child: ChildChips()),
                  IconButton(tooltip: 'Add another child', onPressed: () => signUp(context, s.id, self: false), icon: const Icon(LucideIcons.userPlus, size: 20)),
                ],
              ),
            if (v.subjects.isEmpty || v.free.isEmpty) times,
            // a lesson that can be joined comes before everything else
            if (!doorOpen) PracticeGroup(student: student),
            Group(
              title: 'Coming lessons',
              children: [for (final l in v.lessons) LessonRow(l, forStudent: student)],
            ),
            if (doorOpen) PracticeGroup(student: student),
            Group(
              title: 'Watch again',
              children: [for (final (r, subject) in v.again) RecordedRow(r, subject: subject, student: student)],
            ),
            Group(
              title: 'Subjects',
              empty: can ? 'None yet. Tap + to take one.' : 'None yet.',
              children: [
                for (final t in v.subjects)
                  Item(
                    icon: Icons.menu_book_outlined,
                    tint: t.bill?.late() ?? false
                        ? Tint.red
                        : t.status == Enrolled.active
                        ? Tint.teal
                        : t.status == Enrolled.paused
                        ? Tint.muted
                        : Tint.amber,
                    title: t.subject.name,
                    tag: t.kind == 1 ? 'Revision' : t.subject.gradeName,
                    meta: takingWords(t, me: me),
                    action: t.bill == null ? null : 'Pay',
                    primary: t.bill?.late() ?? false,
                    onAction: () => openPay(context, invoice: t.bill?.id),
                    onTap: () => go(context, RecordedPage(subject: t.subject, student: student)),
                    trailing: can
                        ? IconButton(
                            tooltip: 'Change ${t.subject.name}',
                            onPressed: () => _change(context, student, v.name, t),
                            icon: const Icon(LucideIcons.ellipsisVertical, size: 19, color: kMuted),
                          )
                        : null,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _change(BuildContext context, String student, String name, Taking t) async {
    final s = School.of(context);
    final what = await pickOne<String>(
      context,
      title: t.subject.name,
      options: [
        ('watch', 'Recorded lessons', null),
        if (t.status < Enrolled.paused) ('practice', 'Practise a topic', 'Five questions to do now'),
        if (t.status == Enrolled.paused) ('resume', 'Start again', 'Looks for a class at the free times') else ('pause', 'Pause', 'Gives up the place in the class for now'),
        ('stop', 'Stop taking it', 'You can take it again any time'),
      ],
    );
    if (what == null || !context.mounted) return;
    if (what == 'watch') return go(context, RecordedPage(subject: t.subject, student: student));
    if (what == 'practice') return askPractice(context, student, t.subject);
    if (what != 'resume' && t.status == Enrolled.active) {
      final ok = await confirm(
        context,
        title: what == 'pause' ? 'Pause ${t.subject.name}?' : 'Stop ${t.subject.name}?',
        body: [
          '$name leaves this class, and someone else may take the place.',
          if (t.bill == null && (t.until ?? 0) > DateTime.now().millisecondsSinceEpoch) 'It is paid until ${dateWords(t.until!)}.',
        ].join(' '),
        yes: what == 'pause' ? 'Pause' : 'Stop',
        danger: what == 'stop',
      );
      if (!ok) return;
    }
    final a = bytesOf(student), b = bytesOf(t.subject.id);
    s.sync.act(
      'enrolments',
      what,
      switch (what) {
        'pause' => EnrolmentsPause(student: a, subject: b),
        'resume' => EnrolmentsResume(student: a, subject: b),
        _ => EnrolmentsStop(student: a, subject: b),
      },
      what:
          '${what == 'pause'
              ? 'Pause'
              : what == 'resume'
              ? 'Start'
              : 'Stop'} ${t.subject.name} for $name',
      local: (l) => l.put('enrolments', {
        'student': a,
        'subject': b,
        'status': what == 'pause'
            ? Enrolled.paused
            : what == 'resume'
            ? Enrolled.waiting
            : Enrolled.stopped,
        'updated': DateTime.now().millisecondsSinceEpoch,
      }),
    );
    done(
      what == 'pause'
          ? '${t.subject.name} paused.'
          : what == 'resume'
          ? 'Looking for a class.'
          : '${t.subject.name} stopped.',
      offline: !s.sync.online,
    );
  }
}

/// Where a subject stands, in words.
String takingWords(Taking t, {bool me = false}) {
  final has = t.times.isNotEmpty && t.teacher.isNotEmpty;
  final bill = t.bill;
  if (bill?.late() ?? false) return 'Pay to open the lessons again';
  final cls = has ? '${lessonWords(t.times)} · ${t.teacher}' : '';
  return switch (t.status) {
    Enrolled.active => [cls.isEmpty ? 'In a class' : cls, if (bill != null) 'pay by ${dateWords(bill.due)}'].join(' · '),
    Enrolled.forming => 'Class found (${lessonWords(t.times)}), waiting for its teacher',
    Enrolled.paused => 'Paused',
    // moving to another class: the old one goes on until then
    _ => has ? 'Looking for a class at the new times. Until then: $cls' : 'Looking for a class at ${me ? 'your' : 'their'} free times',
  };
}

/// Sheet: full course or revision, then the subject, with its monthly price.
Future<void> takeSubject(BuildContext context, {required String student, required String name, bool needTimes = false}) async {
  final s = School.of(context), db = s.db;
  final taken = {for (final t in takingOf(db, student)) t.subject.id};
  final all = [
    for (final x in subjectsOf(db))
      if (!taken.contains(x.id)) x,
  ];
  if (all.isEmpty) return toast('No more subjects to take.');
  final prices = {for (final p in db.select('SELECT subject, kind, amount FROM prices')) '${hexOf(p['subject'])}|${p['kind']}': p['amount'] as int};
  final grades = <String, String>{for (final x in all) x.grade: x.gradeName};
  // start at the grade of a subject they already take
  var grade = takingOf(db, student).map((t) => t.subject.grade).where(grades.containsKey).firstOrNull ?? grades.keys.first;
  var kind = s.access.self == student ? 0 : 1;
  String? pick;
  await openSheet<void>(
    context,
    title: 'Take a subject',
    action: 'Join',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Segments<int>(items: const [(1, 'Revision'), (0, 'Full course')], value: kind, onChanged: (v) => set(() => kind = v)),
          const SizedBox(height: 8),
          Text(kind == 1 ? 'Goes over the topics the class finds hardest.' : 'Every topic, from the first one.', style: Ex.mutedSmall),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: grade,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Grade'),
            items: [for (final g in grades.entries) DropdownMenuItem(value: g.key, child: Text(g.value))],
            onChanged: (v) => set(() => (grade = v!, pick = null)),
          ),
          const SizedBox(height: 14),
          CardList([
            for (final x in all.where((x) => x.grade == grade))
              Item(
                icon: pick == x.id ? Icons.check_circle_outline : Icons.menu_book_outlined,
                tint: pick == x.id ? Tint.teal : Tint.ink,
                title: x.name,
                right: prices['${x.id}|$kind'] == null ? null : '${s.cash(prices['${x.id}|$kind'])} a month',
                onTap: () => set(() => pick = x.id),
              ),
          ]),
          if (prices['$pick|$kind'] != null) ...[const SizedBox(height: 10), Text('Nothing to pay until a class starts.', style: Ex.mutedSmall)],
        ],
      ),
    ),
    onAction: (c) async {
      final x = all.where((x) => x.id == pick).firstOrNull;
      if (x == null) return toast('Pick a subject.', bad: true);
      final now = DateTime.now().millisecondsSinceEpoch;
      s.sync.act(
        'enrolments',
        'join',
        EnrolmentsJoin(student: bytesOf(student), subject: bytesOf(x.id), kind: Int64(kind)),
        what: 'Take ${x.name} for $name',
        local: (l) =>
            l.put('enrolments', {'student': bytesOf(student), 'subject': bytesOf(x.id), 'kind': kind, 'status': Enrolled.waiting, 'since': now, 'created': now, 'updated': now}),
      );
      done(needTimes ? '${x.name} added. Now add the free times.' : '${x.name} added. Looking for a class.', offline: !s.sync.online);
      if (needTimes && context.mounted) go(context, FreeTimesPage(student: student, name: name));
    },
  );
}

// ---------- a teacher ----------

class _Teacher extends StatelessWidget {
  const _Teacher({this.top});
  final Widget? top;
  @override
  Widget build(BuildContext context) => SchoolWatch<({List<Offer> offers, List<Lesson> lessons, List<Subject> skills, List<Span> free})>(
    tables: onlineTables,
    query: (db, s) => (
      offers: offersFor(db, s.meBytes),
      lessons: lessonsOf(db, where: 'm.teacher = ? AND m.status <> 4', args: [s.meBytes], limit: 8),
      skills: [
        for (final k in db.select('SELECT subject FROM skills WHERE teacher = ? ORDER BY created', [s.meBytes])) subjectOf(db, k['subject']),
      ],
      free: spansOf(db, s.meBytes),
    ),
    builder: (context, v) {
      final s = School.of(context);
      final setup = [
        Group(
          title: 'Free times',
          children: [
            Item(
              icon: Icons.schedule,
              tint: v.free.isEmpty ? Tint.amber : Tint.ink,
              title: v.free.isEmpty ? 'No free times yet' : spansWords(v.free),
              meta: v.free.isEmpty ? 'You are only offered classes inside them' : null,
              action: v.free.isEmpty ? 'Add' : null,
              primary: true,
              onTap: () => go(context, const FreeTimesPage()),
            ),
          ],
        ),
        Group(
          title: 'Subjects I can teach',
          trailing: IconButton(tooltip: 'Add a subject', onPressed: () => addSkill(context, s.me, [for (final x in v.skills) x.id]), icon: const Icon(Icons.add, size: 20)),
          empty: 'None yet. Tap + to add one.',
          children: [
            for (final x in v.skills)
              Item(
                icon: Icons.menu_book_outlined,
                title: x.name,
                tag: x.gradeName,
                onTap: () => go(context, RecordedPage(subject: x)),
                trailing: IconButton(
                  tooltip: 'Remove ${x.name}',
                  onPressed: () => removeSkill(context, s.me, x),
                  icon: const Icon(Icons.close, size: 18, color: kMuted),
                ),
              ),
          ],
        ),
      ];
      final ready = v.free.isNotEmpty && v.skills.isNotEmpty;
      return SectionPage(
        rail: ready ? setup : const [],
        children: [
          const Heading('Lessons', quiet: true),
          ?top,
          Group(title: 'Offered to you', children: [for (final o in v.offers) OfferRow(o)]),
          if (!ready) ...setup,
          Group(
            title: 'Coming lessons',
            empty: ready ? 'Nothing yet. New classes are offered to you here.' : null,
            children: [for (final l in v.lessons) LessonRow(l, teaching: true)],
          ),
          const EarnedRow(),
        ],
      );
    },
  );
}

class OfferRow extends StatelessWidget {
  const OfferRow(this.o, {super.key});
  final Offer o;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return Item(
      icon: o.meeting == null ? Icons.groups_outlined : Icons.swap_horiz,
      tint: Tint.amber,
      title: o.subject.full,
      tag: o.meeting == null ? null : 'One lesson',
      meta: [
        o.meeting == null ? lessonWords(o.times) : whenWords(o.starts ?? o.expires),
        plural(o.students, 'student'),
        if (o.amount != null) '${s.cash(o.amount)} a lesson',
        'answer by ${whenWords(o.expires)}',
      ].where((x) => x.isNotEmpty).join(' · '),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Decline',
            onPressed: () => _answer(context, false),
            icon: const Icon(Icons.close, color: Ex.redInk),
          ),
          IconButton.filled(
            tooltip: 'Accept',
            style: IconButton.styleFrom(backgroundColor: Tint.teal.fg, foregroundColor: Colors.white),
            onPressed: () => _answer(context, true),
            icon: const Icon(Icons.check),
          ),
        ],
      ),
    );
  }

  Future<void> _answer(BuildContext context, bool yes) async {
    final s = School.of(context), id = bytesOf(o.id);
    if (!yes &&
        !await confirm(
          context,
          title: 'Decline this ${o.meeting == null ? 'class' : 'lesson'}?',
          body: 'It is offered to another teacher. You will not be offered these times again for two weeks.',
          yes: 'Decline',
          danger: true,
        ))
      return;
    s.sync.act(
      'offers',
      yes ? 'accept' : 'decline',
      yes ? OffersAccept(id: id) : OffersDecline(id: id),
      what: '${yes ? 'Accept' : 'Decline'} ${o.subject.name}',
      local: (l) => l.put('offers', {'id': id, 'status': yes ? 1 : 2, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done(yes ? '${o.subject.name} is yours.' : 'Declined.', offline: !s.sync.online);
  }
}

/// One coming lesson. A teacher can say they cannot make it.
class LessonRow extends StatelessWidget {
  const LessonRow(this.l, {super.key, this.teaching = false, this.forStudent, this.trailing});
  final Lesson l;
  final bool teaching;
  final String? forStudent;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => item(context);

  /// The row as an [Item] (a list that can be selected wraps it).
  Item item(BuildContext context) {
    // a month that is not paid: straight to the bill, not to a closed door
    final bill = forStudent == null ? null : billOf(School.of(context).db, forStudent!, l.subject.id), closed = bill?.late() ?? false;
    return Item(
      icon: LucideIcons.video,
      tint: l.live
          ? Tint.teal
          : l.status == Meeting.uncovered
          ? Tint.amber
          : Tint.ink,
      title: l.subject.name,
      tag: l.live ? 'Live now' : null,
      tagTint: Tint.teal,
      meta: [
        whenWords(l.starts),
        if (l.topic.isNotEmpty) l.topic,
        if (l.status == Meeting.uncovered) 'finding another teacher' else if (teaching) l.streamName else if (l.teacherName.isNotEmpty) l.teacherName,
      ].join(' · '),
      action: l.open()
          ? (teaching
                ? 'Open'
                : closed
                ? 'Pay'
                : forStudent != null
                ? 'Join'
                : 'Look')
          : null,
      primary: forStudent != null || teaching,
      onTap: teaching ? () => go(context, ClassPage(stream: l.stream)) : null,
      onAction: () => closed ? openPay(context, invoice: bill!.id) : openClassroom(context, l, student: forStudent),
      trailing:
          trailing ??
          (teaching && l.status == Meeting.planned && !l.open()
              ? IconButton(
                  tooltip: 'I cannot teach this one',
                  onPressed: () => cannotTeach(context, l),
                  icon: const Icon(Icons.event_busy_outlined, size: 20, color: kMuted),
                )
              : null),
    );
  }
}

Future<void> cannotTeach(BuildContext context, Lesson l) async {
  final s = School.of(context);
  final ok = await confirm(
    context,
    title: 'Not teaching ${whenWords(l.starts)}?',
    body: 'Another ${l.subject.name} teacher is asked to take it. If nobody can, it moves to another time you and the students share.',
    yes: 'Decline',
    danger: true,
  );
  if (!ok) return;
  s.sync.act('meetings', 'absent', MeetingsAbsent(id: bytesOf(l.id)), what: 'Cannot teach ${l.subject.name}, ${whenWords(l.starts)}');
  done('Looking for another teacher.', offline: !s.sync.online);
}

Future<void> addSkill(BuildContext context, String teacher, List<String> has) async {
  final s = School.of(context);
  final all = [
    for (final x in subjectsOf(s.db))
      if (!has.contains(x.id)) x,
  ];
  if (all.isEmpty) return toast('No more subjects to add.');
  final x = await pickOne<Subject>(context, title: 'Add a subject', options: [for (final x in all) (x, x.name, x.gradeName)]);
  if (x == null) return;
  final row = {'teacher': bytesOf(teacher), 'subject': bytesOf(x.id)};
  s.sync.act(
    'skills',
    'add',
    SkillsAdd(teacher: row['teacher'], subject: row['subject']),
    what: 'Teach ${x.full}',
    local: (l) => l.put('skills', {...row, 'created': DateTime.now().millisecondsSinceEpoch}),
  );
  done('${x.name} added.', offline: !s.sync.online);
}

void removeSkill(BuildContext context, String teacher, Subject x) {
  final s = School.of(context), row = {'teacher': bytesOf(teacher), 'subject': bytesOf(x.id)};
  s.sync.act(
    'skills',
    'remove',
    SkillsRemove(teacher: row['teacher'], subject: row['subject']),
    what: 'Stop teaching ${x.full}',
    local: (l) => l.remove('skills', row),
  );
  done('${x.name} removed.', offline: !s.sync.online);
}
