// Money in the online school: what a student still has to pay for a subject, and what teachers have
// earned (services school/docs/protocol.md, "Monthly payments" and "Teacher pay"). The money for a
// teacher is sent outside Eduxal; here it is only written down.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'online_data.dart';

/// The open bill of a subject a student takes.
class Bill {
  Bill(this.id, this.due);
  final String id;
  final int due;

  /// The lessons are closed to them until it is paid.
  bool late([int? at]) => due < (at ?? DateTime.now().millisecondsSinceEpoch);
}

Bill? billOf(Db db, String student, String subject) {
  final r = db.first(
    'SELECT i.id, i.due FROM enrolments e JOIN invoices i ON i.id = e.invoice WHERE e.student = ? AND e.subject = ? AND e.status < ${Enrolled.paused} AND i.status IN (0, 1)',
    [bytesOf(student), bytesOf(subject)],
  );
  return r == null ? null : Bill(hexOf(r['id']), (r['due'] as int?) ?? 0);
}

/// "2 January", with the year when it is another one.
String dateWords(int ms, [DateTime? today]) {
  const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${months[d.month - 1]}${d.year == (today ?? DateTime.now()).year ? '' : ' ${d.year}'}';
}

/// Lessons a teacher taught and was not paid for yet.
class Owed {
  Owed(this.teacher, this.name, this.lessons, this.amount, this.since, this.until);
  final String teacher;
  final String name;
  final int lessons;
  final int amount;
  final int since;

  /// When the last of them began: later lessons are left for the next payment.
  final int until;
}

const _unpaid = 'm.status = ${Meeting.done} AND m.amount > 0 AND m.payout IS NULL AND m.teacher IS NOT NULL';

List<Owed> owedTo(Db db, {Object? teacher}) => [
  for (final r in db.select(
    '''SELECT m.teacher, count(*) AS n, sum(m.amount) AS amount, min(m.starts) AS since, max(m.began) AS until FROM meetings m
       WHERE $_unpaid ${teacher == null ? '' : 'AND m.teacher = ?'} GROUP BY m.teacher ORDER BY amount DESC''',
    [?teacher],
  ))
    Owed(hexOf(r['teacher']), personOf(db, r['teacher']), r['n'] as int, r['amount'] as int, r['since'] as int, r['until'] as int),
];

class Payout {
  Payout(this.id, this.teacher, this.name, this.lessons, this.amount, this.method, this.reference, this.paid);
  final String id;
  final String teacher;
  final String name;
  final int lessons;
  final int amount;
  final int method;
  final String reference;
  final int paid;
  String get how => [payMethods[method.clamp(0, 2)], if (reference.isNotEmpty) reference].join(' · ');
}

const payMethods = ['Cash', 'Mobile money', 'Bank'];

List<Payout> payoutsOf(Db db, {Object? teacher, int limit = 100}) => [
  for (final r in db.select('SELECT * FROM payouts ${teacher == null ? '' : 'WHERE teacher = ?'} ORDER BY paid DESC LIMIT $limit', [?teacher]))
    Payout(
      hexOf(r['id']),
      hexOf(r['teacher']),
      personOf(db, r['teacher']),
      (r['lessons'] as int?) ?? 0,
      (r['amount'] as int?) ?? 0,
      (r['method'] as int?) ?? 0,
      (r['reference'] as String?) ?? '',
      (r['paid'] as int?) ?? 0,
    ),
];

/// Taught lessons with what each earned, newest first: the ones not paid yet, or those of one payment.
List<Item> _taught(SchoolCtx s, String teacher, {String? payout}) => [
  for (final m in s.db.select(
    '''SELECT m.starts, m.amount, s.name FROM meetings m LEFT JOIN streams s ON s.id = m.stream
       WHERE m.teacher = ? AND ${payout == null ? _unpaid : 'm.payout = ?'} ORDER BY m.starts DESC LIMIT 200''',
    [bytesOf(teacher), if (payout != null) bytesOf(payout)],
  ))
    Item(icon: LucideIcons.video, title: (m['name'] as String?) ?? 'Lesson', meta: whenWords(m['starts'] as int), right: s.cash(m['amount'] as int?)),
];

const _tables = {'meetings', 'payouts', 'users', 'streams'};

// ---------- management ----------

/// Management's "Pay": what each teacher is owed, and what was paid.
class TeacherPay extends StatelessWidget {
  const TeacherPay({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<({List<Owed> owed, List<Payout> paid})>(
    tables: _tables,
    query: (db, s) => (owed: owedTo(db), paid: payoutsOf(db)),
    builder: (context, v) {
      final s = School.of(context), can = s.access.anywhere('payouts', 'pay');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Group(
            title: 'To pay',
            empty: 'Nothing. Lessons show here once they are taught.',
            children: [
              for (final o in v.owed)
                Item(
                  icon: Icons.payments_outlined,
                  tint: Tint.amber,
                  title: o.name,
                  meta: '${plural(o.lessons, 'lesson')} since ${dateWords(o.since)}',
                  right: s.cash(o.amount),
                  action: can ? 'Pay' : null,
                  onAction: can ? () => _pay(context, o) : null,
                  onTap: () => _lessons(context, o.name, _taught(s, o.teacher)),
                ),
            ],
          ),
          Group(title: 'Paid', children: [for (final p in v.paid) _PaidRow(p)]),
        ],
      );
    },
  );

  Future<void> _pay(BuildContext context, Owed o) async {
    final s = School.of(context);
    await openForm(
      context,
      title: 'Pay ${o.name} ${s.cash(o.amount)}',
      intro: 'For ${plural(o.lessons, 'lesson')}. Send the money first, then save it here.',
      submit: 'Save',
      fields: [
        FieldSpec('method', 'Sent by', type: FieldType.select, required: true, value: '1', options: [for (final (i, m) in payMethods.indexed) ('$i', m)]),
        const FieldSpec('reference', 'Reference', max: 80),
      ],
      onSubmit: (v) async {
        final id = newId(), now = DateTime.now().millisecondsSinceEpoch, method = int.parse(v.text('method')!), reference = v.text('reference');
        final lessons = s.db.select('SELECT m.id FROM meetings m WHERE $_unpaid AND m.teacher = ? AND m.began <= ?', [bytesOf(o.teacher), o.until]);
        s.sync.act(
          'payouts',
          'pay',
          PayoutsPay(id: id, teacher: bytesOf(o.teacher), until: Int64(o.until), amount: Int64(o.amount), method: Int64(method), reference: reference),
          what: 'Paid ${o.name} ${s.cash(o.amount)}',
          local: (l) {
            l.put('payouts', {
              'id': id,
              'teacher': bytesOf(o.teacher),
              'lessons': o.lessons,
              'amount': o.amount,
              'until': o.until,
              'method': method,
              'reference': reference,
              'paid': now,
              'staff': s.meBytes,
              'created': now,
            });
            for (final m in lessons) {
              l.put('meetings', {'id': m['id'], 'payout': id});
            }
          },
        );
        done('Saved.', offline: !s.sync.online);
      },
    );
  }
}

void _lessons(BuildContext context, String title, List<Item> rows) => openSheet<void>(context, title: title, builder: (_) => CardList(rows));

class _PaidRow extends StatelessWidget {
  const _PaidRow(this.p, {this.mine = false});
  final Payout p;

  /// In the teacher's own list: no name, and nothing to undo.
  final bool mine;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), undo = !mine && s.access.anywhere('payouts', 'undo'), date = dateWords(p.paid), title = mine ? date : p.name;
    return Item(
      icon: Icons.check_circle_outline,
      tint: Tint.teal,
      title: title,
      meta: '${mine ? '' : '$date · '}${plural(p.lessons, 'lesson')} · ${p.how}',
      right: s.cash(p.amount),
      onTap: () => _lessons(context, '$title, ${s.cash(p.amount)}', _taught(s, p.teacher, payout: p.id)),
      trailing: undo
          ? IconButton(
              tooltip: 'Undo this payment',
              onPressed: () => _undo(context),
              icon: const Icon(Icons.undo, size: 18, color: kMuted),
            )
          : null,
    );
  }

  Future<void> _undo(BuildContext context) async {
    final s = School.of(context), id = bytesOf(p.id);
    if (!await confirm(context, title: 'Undo this payment?', body: '${p.name} is owed ${s.cash(p.amount)} again. No money moves.', yes: 'Undo', danger: true)) return;
    final lessons = s.db.select('SELECT id FROM meetings WHERE payout = ?', [id]);
    s.sync.act(
      'payouts',
      'undo',
      PayoutsUndo(id: id),
      what: 'Undo a payment to ${p.name}',
      local: (l) {
        for (final m in lessons) {
          l.put('meetings', {'id': m['id'], 'payout': null});
        }
        l.remove('payouts', {'id': id});
      },
    );
    done('Undone.', offline: !s.sync.online);
  }
}

// ---------- a teacher ----------

/// A teacher's own earnings: one row that opens the rest.
class EarnedRow extends StatelessWidget {
  const EarnedRow({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<({Owed? owed, Payout? last})>(
    tables: _tables,
    query: (db, s) => (owed: owedTo(db, teacher: s.meBytes).firstOrNull, last: payoutsOf(db, teacher: s.meBytes, limit: 1).firstOrNull),
    builder: (context, v) {
      final s = School.of(context), o = v.owed, p = v.last;
      if (o == null && p == null) return const SizedBox.shrink();
      return Group(
        title: 'Pay',
        children: [
          Item(
            icon: Icons.payments_outlined,
            tint: Tint.teal,
            title: o == null ? 'All lessons paid' : 'To be paid',
            meta: o == null ? 'Last paid ${dateWords(p!.paid)}' : '${plural(o.lessons, 'lesson')} since ${dateWords(o.since)}',
            right: o == null ? null : s.cash(o.amount),
            onTap: () => go(context, const EarnedPage()),
          ),
        ],
      );
    },
  );
}

class EarnedPage extends StatelessWidget {
  const EarnedPage({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<({Owed? owed, List<Payout> paid})>(
    tables: _tables,
    query: (db, s) => (owed: owedTo(db, teacher: s.meBytes).firstOrNull, paid: payoutsOf(db, teacher: s.meBytes)),
    builder: (context, v) {
      final s = School.of(context), o = v.owed, paid = v.paid;
      final taught = _taught(s, s.me);
      final total = paid.fold<int>(0, (n, p) => n + p.amount);
      return DetailPage(
        kind: 'Pay',
        hero: DetailHero(
          leading: HeroIcon(Icons.payments_outlined),
          title: 'Pay for lessons',
          subtitle: o == null ? (paid.isEmpty ? 'Nothing taught yet' : 'All lessons paid') : '${plural(o.lessons, 'lesson')} since ${dateWords(o.since)} to be paid',
          closeRoom: false,
        ),
        facts: [
          KeyFact('To be paid', s.cash(o?.amount ?? 0), tone: o == null ? null : Tone.wait),
          KeyFact('Last paid', paid.isEmpty ? 'Not yet' : dateWords(paid.first.paid)),
          KeyFact('Paid so far', s.cash(total)),
          KeyFact('Payments', '${paid.length}'),
        ],
        children: [
          Group(title: 'To be paid', count: taught.length, empty: 'Nothing.', children: taught),
          Group(title: 'Paid', count: paid.length, empty: 'No payments yet.', children: [for (final p in paid) _PaidRow(p, mine: true)]),
        ],
      );
    },
  );
}
