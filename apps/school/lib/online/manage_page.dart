// "Online classes": how the online school's management runs it. Classes (who teaches, who waits),
// lessons to move or call off, monthly prices and what teachers earn, and how classes are made.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../api.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../screens/specialties.dart' show chooseTeacher;
import '../ui/scope.dart';
import 'class_page.dart' show chooseTopic;
import 'lessons_page.dart' show LessonRow;
import 'online_data.dart';
import 'pay.dart' show TeacherPay;
import 'recorded.dart';
import 'times.dart';

enum _Tab { classes, lessons, prices, pay }

class ManagePage extends StatefulWidget {
  const ManagePage({super.key, this.tab = 0});
  final int tab;
  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  late var _tab = _Tab.values[widget.tab];
  @override
  Widget build(BuildContext context) {
    final a = School.of(context).access;
    // whoever only pays people (a bursar) has nothing else to do here
    if (!a.anywhere('settings', 'online')) return const SectionPage(children: [Heading('Online classes', quiet: true), SizedBox(height: 6), TeacherPay()]);
    return SectionPage(
      children: [
        Heading('Online classes', quiet: true, trailing: _tab == _Tab.lessons ? const MakeTool(make: Make('meetings')) : null),
        const SizedBox(height: 6),
        Segments<_Tab>(
          items: [
            const (_Tab.classes, 'Classes'),
            const (_Tab.lessons, 'Lessons'),
            const (_Tab.prices, 'Prices'),
            if (a.anywhere('payouts', 'pay')) const (_Tab.pay, 'Pay'),
          ],
          value: _tab,
          onChanged: (v) => setState(() => _tab = v),
        ),
        TabBody(
          id: _tab,
          child: switch (_tab) {
            _Tab.classes => const _Classes(),
            _Tab.lessons => const _Lessons(),
            _Tab.prices => const _Prices(),
            _Tab.pay => const TeacherPay(),
          },
        ),
      ],
    );
  }
}

Widget _column(List<Widget> children) => NoChrome(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children));

// ---------- classes ----------

class _Class {
  _Class(this.id, this.name, this.subject, this.kind, this.adult, this.size, this.teacher, this.asked, this.times);
  final String id;
  final String name;
  final Subject subject;
  final int kind;
  final bool adult;
  final int size;
  final String teacher;

  /// The teacher it is offered to now.
  final String asked;
  final List<Span> times;
}

class _Classes extends StatelessWidget {
  const _Classes();
  @override
  Widget build(BuildContext context) => SchoolWatch<({List<_Class> all, List<(Subject, int, int)> waiting})>(
    tables: onlineTables,
    query: (db, s) => (
      all: [
        for (final r in db.select('''SELECT s.id, s.name, s.subject, s.kind, s.adult, a.teacher,
               (SELECT count(*) FROM placements p WHERE p.stream = s.id AND p."left" IS NULL) AS size,
               (SELECT o.teacher FROM offers o WHERE o.stream = s.id AND o.meeting IS NULL AND o.status = 0 LIMIT 1) AS asked
             FROM streams s LEFT JOIN allocations a ON a.stream = s.id AND a.subject = s.subject
             WHERE s.subject IS NOT NULL AND s.closed IS NULL ORDER BY a.teacher IS NOT NULL, s.name'''))
          _Class(
            hexOf(r['id']),
            (r['name'] as String?) ?? '',
            subjectOf(db, r['subject']),
            (r['kind'] as int?) ?? 0,
            r['adult'] == 1,
            (r['size'] as int?) ?? 0,
            personOf(db, r['teacher']),
            personOf(db, r['asked']),
            spansOf(db, r['id']),
          ),
      ],
      waiting: [
        for (final r in db.select('SELECT subject, kind, count(*) AS n FROM enrolments WHERE status = 0 GROUP BY subject, kind ORDER BY n DESC'))
          (subjectOf(db, r['subject']), (r['kind'] as int?) ?? 0, r['n'] as int),
      ],
    ),
    builder: (context, v) => _column([
      ManagedList<_Class>(
        id: 'online-classes',
        what: 'classes',
        specs: [
          FilterSpec('subject', 'Subject', [for (final x in {for (final c in v.all) c.subject.name}.toList()..sort()) (x, x)]),
          FilterSpec('grade', 'Grade', [for (final x in {for (final c in v.all) c.adult ? 'Adults' : c.subject.gradeName}.where((x) => x.isNotEmpty)) (x, x)]),
          const FilterSpec('teacher', 'Teacher', [('has', 'Has a teacher'), ('asked', 'Offered to a teacher'), ('none', 'Needs a teacher')]),
        ],
        rowsFor: (f) => [
          for (final c in v.all)
            if ((f['subject'] == null || c.subject.name == f['subject']) &&
                (f['grade'] == null || (c.adult ? 'Adults' : c.subject.gradeName) == f['grade']) &&
                (f['teacher'] == null || (f['teacher'] == 'has' ? c.teacher.isNotEmpty : (f['teacher'] == 'asked' ? c.teacher.isEmpty && c.asked.isNotEmpty : c.teacher.isEmpty && c.asked.isEmpty))))
              c,
        ],
        keyOf: (c) => c.id,
        empty: const Group(title: 'Classes', empty: 'None yet. A class is made as soon as enough students and a teacher share the same free times.', children: []),
        builder: (context, rows, sel) => Group(
          title: 'Classes',
          children: [
            for (final c in rows)
              Item(
                icon: Icons.groups_outlined,
                tint: c.teacher.isEmpty ? Tint.amber : Tint.teal,
                title: c.name,
                tag: c.adult ? 'Adults' : c.subject.gradeName,
                meta: [
                  lessonWords(c.times),
                  c.teacher.isNotEmpty
                      ? c.teacher
                      : c.asked.isNotEmpty
                      ? 'offered to ${c.asked}'
                      : 'needs a teacher',
                  if (c.kind == 1) 'revision',
                ].join(' · '),
                right: plural(c.size, 'student'),
                onTap: () => _open(context, c),
              ),
          ],
        ),
      ),
      Group(
        title: 'Waiting for a class',
        children: [
          for (final (subject, kind, count) in v.waiting)
            Item(icon: LucideIcons.hourglass, tint: Tint.amber, title: subject.full, meta: kind == 1 ? 'Revision' : 'Full course', right: plural(count, 'student')),
        ],
      ),
    ]),
  );

  void _open(BuildContext context, _Class c) {
    final s = School.of(context);
    final students = [
      for (final r in s.db.select('SELECT t.name FROM placements p JOIN students t ON t.id = p.student WHERE p.stream = ? AND p."left" IS NULL ORDER BY t.name', [bytesOf(c.id)]))
        (r['name'] as String?) ?? '',
    ];
    final canOffer = c.teacher.isEmpty && s.access.anywhere('offers', 'make');
    openSheet<void>(
      context,
      title: c.name,
      action: canOffer ? 'Offer' : null,
      // same order as every detail page: what needs attention, then the people, then the reference facts
      builder: (_) => _column([
        NeedsAttention([if (c.teacher.isEmpty) (text: c.asked.isNotEmpty ? 'Waiting for ${c.asked} to accept' : 'No teacher yet', tone: Tone.wait)]),
        Group(
          title: 'Students',
          count: students.length,
          top: 0,
          empty: 'No students yet.',
          children: [for (final n in students) Item(icon: Icons.person_outline, leading: Face(n), title: n)],
        ),
        Group(
          title: 'Details',
          top: 20,
          children: [
            InfoRow('Lessons', lessonWords(c.times)),
            InfoRow(
              'Teacher',
              c.teacher.isNotEmpty
                  ? c.teacher
                  : c.asked.isNotEmpty
                  ? 'Offered to ${c.asked}'
                  : 'None yet',
            ),
          ],
        ),
      ]),
      onAction: (_) async {
        final t = await _pickTeacher(context, c.subject.id, 'Offer ${c.name}');
        if (t == null) return;
        s.sync.act(
          'offers',
          'make',
          OffersMake(id: newId(), stream: bytesOf(c.id), teacher: bytesOf(t)),
          what: 'Offer ${c.name}',
        );
        done('Offered.', offline: !s.sync.online);
      },
    );
  }
}

/// Teachers, those trained for the subject (their specialties) or who teach it already first and marked; another teacher can still be chosen,
/// after a warning. A teacher with no specialties set is never held back.
Future<String?> _pickTeacher(BuildContext context, String subject, String title, {String? except}) {
  final db = School.of(context).db;
  final name = (db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(subject)]) as String?) ?? '';
  final fits = {
    for (final r in db.select('SELECT teacher FROM skills WHERE subject = ?', [bytesOf(subject)])) hexOf(r['teacher']),
  };
  return chooseTeacher(context, subject: name, title: title, except: except, fits: fits);
}

// ---------- lessons ----------

class _Lessons extends StatelessWidget {
  const _Lessons();
  @override
  Widget build(BuildContext context) => SchoolWatch<({List<Lesson> coming, List<(Recorded, Subject)> taught})>(
    tables: onlineTables,
    query: (db, s) => (coming: lessonsOf(db, limit: 100), taught: recordedHere(s, limit: 60)),
    builder: (context, v) => _column([
      ManagedList<Lesson>(
        id: 'online-coming',
        what: 'lessons',
        specs: [
          FilterSpec('subject', 'Subject', [for (final x in {for (final l in v.coming) l.subject.name}.toList()..sort()) (x, x)]),
          FilterSpec('teacher', 'Teacher', [for (final x in {for (final l in v.coming) if (l.teacherName.isNotEmpty) l.teacherName}.toList()..sort()) (x, x)]),
        ],
        rowsFor: (f) => [
          for (final l in v.coming)
            if ((f['subject'] == null || l.subject.name == f['subject']) && (f['teacher'] == null || l.teacherName == f['teacher'])) l,
        ],
        keyOf: (l) => l.id,
        actions: [
          if (School.of(context).access.anywhere('meetings', 'cancel'))
            BulkAction<Lesson>(
              icon: LucideIcons.calendarX,
              label: 'Call off',
              danger: true,
              done: 'called off',
              reason: (l) => l.open() ? 'it is on now' : null,
              ask: BulkAsk(title: 'Call off these lessons? Students and their parents are told.', yes: 'Call off', names: (l) => '${l.subject.name}, ${whenWords(l.starts)}'),
              run: (l) async {
                callOffNow(School.of(context), l);
                return null;
              },
            ),
        ],
        empty: const Group(title: 'Coming lessons', empty: 'None yet.', children: []),
        builder: (context, rows, sel) => Group(
          title: 'Coming lessons',
          children: [
            for (final l in rows)
              SelectableItem(
                id: l.id,
                item: LessonRow(
                  l,
                  trailing: l.open()
                      ? null
                      : IconButton(
                          tooltip: 'Change this lesson',
                          onPressed: () => _change(context, l),
                          icon: const Icon(LucideIcons.ellipsisVertical, size: 19, color: kMuted),
                        ),
                ).item(context),
              ),
          ],
        ),
      ),
      ManagedList<(Recorded, Subject)>(
        id: 'online-recorded',
        what: 'recordings',
        specs: [
          FilterSpec('subject', 'Subject', [for (final x in {for (final r in v.taught) r.$2.full}.toList()..sort()) (x, x)]),
        ],
        rowsFor: (f) => [
          for (final r in v.taught)
            if (f['subject'] == null || r.$2.full == f['subject']) r,
        ],
        keyOf: (r) => r.$1.id,
        actions: [
          if (School.of(context).access.anywhere('meetings', 'cancel'))
            BulkAction<(Recorded, Subject)>(
              icon: Icons.delete_outline,
              label: 'Delete',
              danger: true,
              done: 'deleted',
              reason: (r) => School.of(context).sync.online ? null : 'needs a connection',
              ask: BulkAsk(title: 'Delete these recordings?', yes: 'Delete', names: (r) => r.$1.topic.isEmpty ? 'A lesson' : r.$1.topic),
              run: (r) async {
                final s = School.of(context);
                try {
                  await api.c.delete('/schools/${s.id}/recordings/${r.$1.id}');
                  return null;
                } on ApiError catch (e) {
                  return e.message;
                }
              },
            ),
        ],
        builder: (context, rows, sel) => Group(
          title: 'Recorded',
          children: [
            for (final (r, subject) in rows)
              SelectableItem(
                id: r.id,
                item: RecordedRow(
                  r,
                  subject: subject,
                  trailing: School.of(context).access.anywhere('meetings', 'cancel')
                      ? IconButton(
                          tooltip: 'Delete this recording',
                          onPressed: () => _erase(context, r),
                          icon: const Icon(Icons.delete_outline, size: 19, color: kMuted),
                        )
                      : null,
                ).item(context),
              ),
          ],
        ),
      ),
    ]),
  );

  Future<void> _erase(BuildContext context, Recorded r) async {
    final s = School.of(context);
    if (!await confirm(
      context,
      title: 'Delete this recording?',
      body: '${r.topic.isEmpty ? 'The lesson' : r.topic}, ${whenWords(r.starts)}. Nobody can watch it again.',
      yes: 'Delete',
      danger: true,
    ))
      return;
    try {
      await api.c.delete('/schools/${s.id}/recordings/${r.id}');
      done('Deleted.');
    } on ApiError catch (e) {
      toast(e.message, bad: true);
    }
  }

  Future<void> _change(BuildContext context, Lesson l) async {
    final s = School.of(context), id = bytesOf(l.id), when = whenWords(l.starts);
    final what = await pickOne<String>(
      context,
      title: '${l.subject.name}, $when',
      options: const [
        ('topic', 'Choose the topic', null),
        ('ask', 'Ask another teacher', 'They still have to accept'),
        ('move', 'Move it', null),
        ('cancel', 'Call it off', 'Students and their parents are told'),
      ],
    );
    if (what == null || !context.mounted) return;
    switch (what) {
      case 'topic':
        await chooseTopic(context, l);
      case 'ask':
        final t = await _pickTeacher(context, l.subject.id, 'Who could teach it?', except: l.teacher);
        if (t == null) return;
        s.sync.act(
          'meetings',
          'ask',
          MeetingsAsk(id: id, offer: newId(), teacher: bytesOf(t)),
          what: 'Ask another teacher for ${l.subject.name}, $when',
        );
        done('Asked.', offline: !s.sync.online);
      case 'move':
        await openForm(
          context,
          title: 'Move ${l.subject.name}',
          intro: 'Students and their parents are told the new time.',
          submit: 'Move',
          fields: [FieldSpec('starts', 'New time', type: FieldType.dateTime, required: true, value: l.starts)],
          onSubmit: (v) async {
            final at = v.ms('starts');
            if (at == null || at <= DateTime.now().millisecondsSinceEpoch) throw ApiError(400, 'starts', 'Pick a time that is still to come.');
            s.sync.act(
              'meetings',
              'move',
              MeetingsMove(id: id, starts: Int64(at)),
              what: 'Move ${l.subject.name} from $when',
              local: (x) => x.put('meetings', {'id': id, 'starts': at, 'ends': at + l.ends - l.starts}),
            );
            done('Moved to ${whenWords(at)}.', offline: !s.sync.online);
          },
        );
      case 'cancel':
        if (!await confirm(context, title: 'Call off this lesson?', body: '${l.streamName}, $when. Students and their parents are told.', yes: 'Cancel', no: 'Keep', danger: true))
          return;
        callOffNow(s, l);
        done('Called off.', offline: !s.sync.online);
    }
  }
}

/// meetings.cancel with its local change (the caller asked first).
void callOffNow(SchoolCtx s, Lesson l) => s.sync.act(
  'meetings',
  'cancel',
  MeetingsCancel(id: bytesOf(l.id)),
  what: 'Call off ${l.subject.name}, ${whenWords(l.starts)}',
  local: (x) => x.put('meetings', {'id': bytesOf(l.id), 'status': Meeting.cancelled}),
);

// ---------- prices and rates ----------

class _Prices extends StatelessWidget {
  const _Prices();
  @override
  Widget build(BuildContext context) => SchoolWatch<({List<Subject> subjects, Map<String, int> prices, List<Rec> rates})>(
    tables: const {'prices', 'rates', 'subjects', 'grades', 'users'},
    query: (db, s) => (
      subjects: subjectsOf(db),
      prices: {for (final p in db.select('SELECT subject, kind, amount FROM prices')) '${hexOf(p['subject'])}|${p['kind']}': p['amount'] as int},
      rates: db.select('SELECT id, subject, teacher, amount FROM rates ORDER BY teacher IS NOT NULL, subject IS NOT NULL'),
    ),
    builder: (context, v) {
      final s = School.of(context);
      String price(Subject x, int kind) => v.prices['${x.id}|$kind'] == null ? 'not set' : s.cash(v.prices['${x.id}|$kind']);
      final grades = <String>{for (final x in v.subjects) x.gradeName};
      return _column([
        Group(
          title: 'Teachers earn, per lesson',
          trailing: IconButton(tooltip: 'Add a rate', onPressed: () => _rate(context), icon: const Icon(Icons.add, size: 20)),
          empty: 'Not set yet.',
          children: [
            for (final r in v.rates)
              Item(
                icon: Icons.payments_outlined,
                title: _whose(s.db, r),
                right: s.cash(r['amount'] as int?),
                rightTint: Tint.teal,
                onTap: () => _rate(context, r),
                trailing: r['subject'] == null && r['teacher'] == null
                    ? null
                    : IconButton(
                        tooltip: 'Remove this rate',
                        icon: const Icon(Icons.close, size: 18, color: kMuted),
                        onPressed: () {
                          s.sync.act(
                            'rates',
                            'remove',
                            RatesRemove(id: r['id'] as List<int>),
                            what: 'Remove the rate for ${_whose(s.db, r)}',
                            local: (l) => l.remove('rates', {'id': r['id']}),
                          );
                          done('Removed.', offline: !s.sync.online);
                        },
                      ),
              ),
          ],
        ),
        for (final g in grades)
          Group(
            title: g.isEmpty ? 'Monthly prices' : '$g, a month',
            children: [
              for (final x in v.subjects.where((x) => x.gradeName == g))
                Item(
                  icon: Icons.menu_book_outlined,
                  title: x.name,
                  meta: 'Revision ${price(x, 1)} · full course ${price(x, 0)}',
                  onTap: () => _price(context, x, v.prices['${x.id}|1'], v.prices['${x.id}|0']),
                ),
            ],
          ),
      ]);
    },
  );

  static String _whose(Db db, Rec r) {
    final who = r['teacher'] == null ? null : personOf(db, r['teacher']), what = r['subject'] == null ? null : subjectOf(db, r['subject']).full;
    return who == null && what == null ? 'Every lesson' : [?who, ?what].join(' · ');
  }

  static String _units(int? cents) => cents == null ? '' : (cents % 100 == 0 ? '${cents ~/ 100}' : (cents / 100).toStringAsFixed(2));
  static int? _cents(String? text) {
    if (text == null) return null;
    final v = double.tryParse(text.replaceAll(',', ''));
    if (v == null || v < 0) throw ApiError(400, 'amount', 'Type the amount as a number.');
    return (v * 100).round();
  }

  Future<void> _price(BuildContext context, Subject x, int? revision, int? course) async {
    final s = School.of(context);
    await openForm(
      context,
      title: x.full,
      intro: 'What a student pays each month.',
      submit: 'Save',
      fields: [
        FieldSpec('1', 'Revision (${s.currency})', type: FieldType.number, value: _units(revision)),
        FieldSpec('0', 'Full course (${s.currency})', type: FieldType.number, value: _units(course)),
      ],
      onSubmit: (v) async {
        final id = bytesOf(x.id), now = DateTime.now().millisecondsSinceEpoch;
        final next = [(1, _cents(v.text('1')), revision), (0, _cents(v.text('0')), course)];
        for (final (kind, amount, before) in next) {
          if (amount == before) continue;
          final row = {'subject': id, 'kind': kind};
          if (amount == null) {
            s.sync.act(
              'prices',
              'remove',
              PricesRemove(subject: id, kind: Int64(kind)),
              what: 'Remove a price of ${x.full}',
              local: (l) => l.remove('prices', row),
            );
          } else {
            s.sync.act(
              'prices',
              'set',
              PricesSet(subject: id, kind: Int64(kind), amount: Int64(amount)),
              what: 'Set a price of ${x.full}',
              local: (l) => l.put('prices', {...row, 'amount': amount, 'updated': now}),
            );
          }
        }
        done('Prices saved.', offline: !s.sync.online);
      },
    );
  }

  Future<void> _rate(BuildContext context, [Rec? old]) async {
    final s = School.of(context);
    final teachers = s.db.select('SELECT t.user, u.name FROM teachers t JOIN users u ON u.id = t.user ORDER BY u.name');
    await openForm(
      context,
      title: old == null ? 'Add a rate' : _whose(s.db, old),
      intro: old == null ? 'The most exact one counts: a teacher\'s own rate before the subject\'s, and that before the general one.' : null,
      submit: 'Save',
      fields: [
        if (old == null) ...[
          FieldSpec(
            'teacher',
            'Teacher',
            type: FieldType.select,
            value: '',
            options: [('', 'Every teacher'), for (final t in teachers) (hexOf(t['user']), (t['name'] as String?) ?? '')],
          ),
          FieldSpec('subject', 'Subject', type: FieldType.select, value: '', options: [('', 'Every subject'), for (final x in subjectsOf(s.db)) (x.id, x.full)]),
        ],
        FieldSpec('amount', 'For each lesson (${s.currency})', type: FieldType.number, required: true, value: _units(old?['amount'] as int?)),
      ],
      onSubmit: (v) async {
        final amount = _cents(v.text('amount'))!;
        List<int>? pick(String k) => old != null ? old[k] as List<int>? : (v.text(k) == null ? null : bytesOf(v.text(k)!));
        final subject = pick('subject'), teacher = pick('teacher');
        final same = s.db.first('SELECT id FROM rates WHERE subject IS ? AND teacher IS ?', [subject, teacher]);
        final id = (same?['id'] ?? newId()) as List<int>;
        s.sync.act(
          'rates',
          'set',
          RatesSet(id: id, subject: subject, teacher: teacher, amount: Int64(amount)),
          what: 'Set what a lesson earns',
          local: (l) => l.put('rates', {'id': id, 'subject': subject, 'teacher': teacher, 'amount': amount, 'updated': DateTime.now().millisecondsSinceEpoch}),
        );
        done('Rate saved.', offline: !s.sync.online);
      },
    );
  }
}

// ---------- how classes are made ----------

/// How online classes are made (class size, lessons in a subject, length, recording): a part of Settings.
class OnlineRules extends StatelessWidget {
  const OnlineRules({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<Rec>(
    tables: const {'settings'},
    query: (db, s) => db.first('SELECT low, high, minutes, daily, weekly, record FROM settings LIMIT 1') ?? const {},
    builder: (context, r) {
      final low = (r['low'] as int?) ?? 5,
          high = (r['high'] as int?) ?? 20,
          minutes = (r['minutes'] as int?) ?? 60,
          daily = r['daily'] == 1,
          weekly = (r['weekly'] as int?) ?? 2,
          record = r['record'] != 0;
      void edit() => _edit(context, low, high, minutes, daily, weekly, record);
      return _column([
        Group(
          title: 'How classes are made',
          children: [
            Item(icon: Icons.groups_outlined, title: 'Class size', right: '$low to $high students', onTap: edit),
            Item(icon: Icons.date_range_outlined, title: 'Lessons in each subject', right: daily ? 'Every day they share' : '$weekly a week', onTap: edit),
            Item(icon: Icons.schedule, title: 'Length of a lesson', right: '$minutes minutes', onTap: edit),
            Item(icon: LucideIcons.circlePlay, title: 'Record lessons', right: record ? 'Yes' : 'No', onTap: edit),
          ],
        ),
        const SizedBox(height: 12),
        Text('Changes count for new classes. Classes already running keep their times.', style: Ex.mutedSmall),
      ]);
    },
  );

  Future<void> _edit(BuildContext context, int low, int high, int minutes, bool daily, int weekly, bool record) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'How classes are made',
      submit: 'Save',
      fields: [
        FieldSpec('low', 'Start a class at (students)', type: FieldType.number, required: true, value: '$low'),
        FieldSpec('high', 'At most (students)', type: FieldType.number, required: true, value: '$high'),
        FieldSpec(
          'often',
          'Lessons in each subject',
          type: FieldType.select,
          required: true,
          value: daily ? 'daily' : '$weekly',
          options: [('daily', 'Every day they share'), for (var i = 1; i <= 7; i++) ('$i', i == 1 ? 'Once a week' : '$i a week')],
        ),
        FieldSpec(
          'minutes',
          'Length of a lesson',
          type: FieldType.select,
          required: true,
          value: '$minutes',
          options: [
            for (final m in {30, 45, 60, 75, 90, 120, minutes}) ('$m', '$m minutes'),
          ],
        ),
        FieldSpec(
          'record',
          'Record lessons',
          type: FieldType.select,
          required: true,
          value: record ? 'yes' : 'no',
          options: const [('yes', 'Yes, only the teacher'), ('no', 'No')],
        ),
      ],
      onSubmit: (v) async {
        final a = int.tryParse(v.text('low') ?? ''), b = int.tryParse(v.text('high') ?? '');
        if (a == null || a < 1) throw ApiError(400, 'low', 'A class starts with at least one student.');
        if (b == null || b < a || b > 100) throw ApiError(400, 'high', 'The most students must be from $a to 100.');
        final often = v.text('often')!, every = often == 'daily', times = every ? weekly : int.parse(often), length = int.parse(v.text('minutes')!);
        s.sync.act(
          'settings',
          'online',
          SettingsOnline(low: Int64(a), high: Int64(b), minutes: Int64(length), daily: every, weekly: Int64(times), record: v.text('record') == 'yes'),
          what: 'Change how online classes are made',
          local: (l) => l.put('settings', {
            'id': bytesOf(s.id),
            'low': a,
            'high': b,
            'minutes': length,
            'daily': every ? 1 : 0,
            'weekly': times,
            'record': v.text('record') == 'yes' ? 1 : 0,
            'updated': DateTime.now().millisecondsSinceEpoch,
          }),
        );
        done('Saved.', offline: !s.sync.online);
      },
    );
  }
}
