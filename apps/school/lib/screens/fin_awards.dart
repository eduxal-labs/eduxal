// Finance > Scholarships: bursaries, scholarships, discounts and waivers (the waivers that were there, extended) with sponsors as records of their own: contact,
// what they promised, what they paid and for which students. An award is by amount, percentage or fee line, for a term, a year or until it is ended, for
// several students at once, and someone else approves it. A sponsor's payment for many students is split over them in one entry, and a sponsor has a
// report and a statement as a PDF.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare, monthName;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/filters.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import '../ui/selection.dart';
import 'fees_edit.dart' show approveWaiver, endWaiver;
import 'fin_forms.dart';
import 'fin_kit.dart';
import 'fin_list.dart';
import 'fin_pdf.dart';
import 'office_b_common.dart';
import 'office_b_fees.dart' show waiverKinds, waiverLine;
import 'waiver_new.dart' show NewWaiverPage, waiverLasts;

int _now() => DateTime.now().millisecondsSinceEpoch;
int _midnight(int ms) => (ms ~/ 86400000) * 86400000;

class FinScholarships extends StatelessWidget {
  const FinScholarships({super.key, this.start});
  final String? start;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<int>(
      tables: const {'waivers'},
      query: (db, s) => (db.value('SELECT count(*) FROM waivers WHERE staff IS NULL AND ended IS NULL') as int?) ?? 0,
      builder: (context, waiting) => Subs(
        start: start,
        items: [('awards', waiting > 0 ? 'Awards · $waiting' : 'Awards'), if (a.anywhere('sponsors', 'list')) ('sponsors', 'Sponsors'), if (a.anywhere('sponsor_pays', 'list')) ('payments', 'Payments')],
        top: (context, key) => ActionBar(actions: [
          if (key == 'awards') ('Make awards', Icons.add, a.anywhere('waivers', 'create') || a.anywhere('waivers', 'award') ? () => go(context, const NewWaiverPage()) : null, true),
          if (key == 'sponsors') ('Add a sponsor', Icons.add, a.anywhere('sponsors', 'add') ? () => openSponsorForm(context) : null, true),
          if (key == 'payments') ('Record a sponsor\'s payment', Icons.add, a.anywhere('sponsor_pays', 'split') ? () => splitSponsorPayment(context) : null, true),
        ]),
        build: (context, key) => switch (key) {
          'sponsors' => const SponsorsTab(),
          'payments' => const SponsorPaymentsTab(),
          _ => const AwardsTab(),
        },
      ),
    );
  }
}

class AwardsTab extends StatelessWidget {
  const AwardsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access;
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'waivers', 'students', 'sponsors', 'terms'},
      query: (db, s) => db.select('SELECT w.*, st.name AS sname, st.number AS snumber, sp.name AS spname FROM waivers w JOIN students st ON st.id = w.student LEFT JOIN sponsors sp ON sp.id = w.backer ORDER BY w.ended IS NOT NULL, w.staff IS NOT NULL, w.created DESC LIMIT 2000'),
      builder: (context, rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Explain('An award takes some of the fees off a student\'s invoices: a bursary, a scholarship, a discount or a full waiver. It can be a percentage, an amount or a fee line, for a term, years, or until it is ended. Someone else approves it before it counts.'),
        FinList(
          id: 'fin-awards',
          what: 'awards',
          rows: rows,
          hint: 'Student or sponsor',
          text: (w) => '${w['sname']} ${w['snumber']} ${w['sponsor'] ?? ''} ${w['spname'] ?? ''}',
          specs: [
            FilterSpec('state', 'State', const [('waiting', 'Waiting for approval'), ('in', 'In force'), ('ended', 'Ended')]),
            FilterSpec('kind', 'Kind', [for (var i = 0; i < waiverKinds.length; i++) ('$i', waiverKinds[i])]),
            FilterSpec('sponsor', 'Sponsor', [for (final r in s.db.select('SELECT id, name FROM sponsors ORDER BY name')) (hexOf(r['id']), r['name'] as String)]),
          ],
          match: (w, f) => (f['state'] == null || (f['state'] == 'waiting' ? w['staff'] == null && w['ended'] == null : f['state'] == 'ended' ? w['ended'] != null : w['staff'] != null && w['ended'] == null)) && (f['kind'] == null || '${w['kind']}' == f['kind']) && (f['sponsor'] == null || (w['backer'] != null && hexOf(w['backer']) == f['sponsor'])),
          empty: EmptyPage(icon: Icons.volunteer_activism_outlined, title: 'No awards yet', body: 'Bursaries, scholarships and discounts are made here, for one student or many.', addIcon: a.anywhere('waivers', 'create') ? Icons.add : null, addLabel: a.anywhere('waivers', 'create') ? 'Make awards' : null, onAdd: a.anywhere('waivers', 'create') ? () => go(context, const NewWaiverPage()) : null),
          actions: [
            BulkAction<Row_>(
              icon: Icons.check,
              label: 'Approve',
              done: 'approved',
              reason: (w) => w['staff'] != null ? 'already approved' : w['ended'] != null ? 'ended' : (!a.anywhere('waivers', 'approve') && !a.anywhere('waivers', 'approve_many') ? 'you may not approve awards' : (w['asker'] != null && hexOf(w['asker']) == a.me && (s.db.value('SELECT relaxed FROM settings LIMIT 1') as int?) != 1 ? 'you asked for it yourself' : null)),
              ask: BulkAsk<Row_>(title: 'Approve these awards?', yes: 'Approve', names: (w) => '${w['sname']}: ${waiverLine(s, w, kind: false)}'),
              batch: (list) async {
                s.sync.act('waivers', 'approve_many', WaiversApproveMany(ids: [for (final w in list) w['id'] as List<int>]), what: 'Approved ${list.length} awards', local: (l) {
                  for (final w in list) {
                    l.put('waivers', {...w, 'staff': s.meBytes});
                  }
                });
                return null;
              },
            ),
          ],
          item: (context, w) => Item(
            icon: Icons.volunteer_activism_outlined,
            tint: w['ended'] != null ? Tint.muted : w['staff'] == null ? Tint.amber : Tint.teal,
            title: '${w['sname']} · ${waiverLine(s, w, kind: false)}',
            meta: '${waiverKinds[((w['kind'] as int?) ?? 0).clamp(0, 4)]} · ${w['ended'] != null ? 'ended' : w['staff'] == null ? 'waiting for approval' : 'in force'} · ${waiverLasts(s.db, w)}${w['spname'] != null ? ' · ${w['spname']}' : ''}',
            trailing: w['ended'] == null && (w['staff'] == null ? (a.anywhere('waivers', 'approve') || a.anywhere('waivers', 'delete')) : a.anywhere('waivers', 'end'))
                ? PopupMenuButton<String>(
                    tooltip: 'More',
                    icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
                    onSelected: (v) => v == 'approve' ? approveWaiver(context, w, '${w['sname']}') : endWaiver(context, w, '${w['sname']}'),
                    itemBuilder: (_) => [if (w['staff'] == null && a.anywhere('waivers', 'approve')) const PopupMenuItem(value: 'approve', child: Text('Approve')), PopupMenuItem(value: 'end', child: Text(w['staff'] == null ? 'Delete' : 'End it'))],
                  )
                : null,
          ),
        ),
      ]),
    );
  }
}

// ---- sponsors ----

Future<void> openSponsorForm(BuildContext context, {Map<String, Object?>? sponsor}) async {
  final s = School.of(context);
  final ok = await openForm(
    context,
    title: sponsor == null ? 'Add a sponsor' : 'Change the sponsor',
    intro: 'Someone who pays fees for students: a person, a company, a church, a foundation.',
    submit: sponsor == null ? 'Add' : 'Save',
    fields: [
      FieldSpec('name', 'Name', required: true, max: 80, value: sponsor?['name']),
      FieldSpec('contact', 'Contact person', max: 80, value: sponsor?['contact']),
      FieldSpec('phone', 'Phone', type: FieldType.tel, max: 30, value: sponsor?['phone']),
      FieldSpec('email', 'Email', type: FieldType.email, max: 80, value: sponsor?['email']),
      FieldSpec('promised', 'What they promised', type: FieldType.money, value: sponsor?['promised'] == null ? null : plainMoney(sponsor!['promised'] as int)),
      FieldSpec('note', 'Note', max: 500, type: FieldType.textarea, value: sponsor?['note']),
    ],
    onSubmit: (v) async {
      final promised = centsFrom(v.text('promised')), id = sponsor == null ? newId() : sponsor['id'] as List<int>;
      if (sponsor == null) {
        s.sync.act('sponsors', 'add', SponsorsAdd(id: id, name: v.text('name')!, contact: v.text('contact'), phone: v.text('phone'), email: v.text('email'), promised: promised == null ? null : Int64(promised), note: v.text('note')), what: 'Added the sponsor ${v.text('name')}', local: (l) => l.put('sponsors', {'id': id, 'name': v.text('name'), 'contact': v.text('contact'), 'phone': v.text('phone'), 'email': v.text('email'), 'promised': promised, 'note': v.text('note'), 'closed': 0, 'created': _now(), 'updated': _now()}));
      } else {
        s.sync.act('sponsors', 'edit', SponsorsEdit(id: id, name: v.text('name'), contact: v.text('contact'), phone: v.text('phone'), email: v.text('email'), promised: promised == null ? null : Int64(promised), note: v.text('note')), what: 'Changed the sponsor ${v.text('name')}');
      }
    },
  );
  if (ok) done('Saved.', offline: !s.sync.online);
}

class SponsorsTab extends StatelessWidget {
  const SponsorsTab({super.key});
  @override
  Widget build(BuildContext context) => SchoolWatch<List<Map<String, Object?>>>(
    tables: const {'sponsors', 'waivers', 'payments'},
    query: (db, s) => db.select('SELECT sp.*, (SELECT count(DISTINCT student) FROM waivers w WHERE w.backer = sp.id AND w.ended IS NULL) AS students, (SELECT coalesce(sum(amount), 0) FROM payments p WHERE p.sponsor = sp.id AND p.status IN (0, 1)) AS paid FROM sponsors sp ORDER BY sp.closed, sp.name'),
    builder: (context, rows) => FinList(
      id: 'fin-sponsors',
      what: 'sponsors',
      rows: rows,
      text: (r) => '${r['name']} ${r['contact'] ?? ''}',
      specs: const [FilterSpec('state', 'State', [('open', 'Open'), ('closed', 'Closed')])],
      match: (r, f) => f['state'] == null || (f['state'] == 'closed') == (r['closed'] == 1),
      empty: const EmptyPage(icon: Icons.volunteer_activism_outlined, title: 'No sponsors yet', body: 'Keep a record of each sponsor: what they promised, what they paid and which students they support.'),
      item: (context, r) {
        final s = School.of(context);
        return Item(icon: Icons.volunteer_activism_outlined, tint: r['closed'] == 1 ? Tint.muted : Tint.ink, title: '${r['name']}', meta: '${r['students']} students · paid ${s.cash(r['paid'] as int?)}${r['promised'] != null ? ' of ${s.cash(r['promised'] as int?)} promised' : ''}', chevron: true, onTap: () => go(context, SponsorPage(id: hexOf(r['id']))));
      },
    ),
  );
}

class SponsorPage extends StatelessWidget {
  const SponsorPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = School.of(context), a = s.access, c = s.cash;
    return SchoolWatch<Map<String, Object?>?>(
      tables: const {'sponsors'},
      query: (db, s) => db.first('SELECT * FROM sponsors WHERE id = ?', [bytesOf(id)]),
      builder: (context, sp) {
        if (sp == null) return const DrillPage(title: 'Sponsor', children: [Note('This sponsor is not here.')]);
        return DrillPage(
          title: '${sp['name']}',
          subtitle: 'Sponsor${sp['closed'] == 1 ? ' · closed' : ''}',
          actions: [
            if (a.anywhere('sponsors', 'edit')) tipButton('Change', Icons.edit_outlined, () => openSponsorForm(context, sponsor: sp)),
            if (a.anywhere('sponsors', sp['closed'] == 1 ? 'reopen' : 'close')) tipButton(sp['closed'] == 1 ? 'Open again' : 'Close', sp['closed'] == 1 ? LucideIcons.lockOpen : Icons.lock_outline, () { s.sync.act('sponsors', sp['closed'] == 1 ? 'reopen' : 'close', sp['closed'] == 1 ? SponsorsReopen(id: sp['id'] as List<int>) : SponsorsClose(id: sp['id'] as List<int>), what: 'Changed the sponsor', local: (l) => l.put('sponsors', {...sp, 'closed': sp['closed'] == 1 ? 0 : 1})); }),
          ],
          children: [
            Group(title: 'Contact', top: 8, children: [if (sp['contact'] != null) Item(icon: Icons.person_outline, title: '${sp['contact']}'), if (sp['phone'] != null) Item(icon: Icons.call_outlined, title: '${sp['phone']}'), if (sp['email'] != null) Item(icon: Icons.mark_email_read_outlined, title: '${sp['email']}'), if (sp['note'] != null) Item(icon: Icons.notes_outlined, title: '${sp['note']}')]),
            BooksView(
              what: 'sponsor',
              query: {'id': id},
              builder: (context, d) {
                final students = asRows(d['students']), pays = asRows(d['payments']), awards = asRows(d['awards']);
                final promised = asInt(d['promised']), paid = asInt(d['paid']);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: 14),
                  Figures(children: [Figure(label: 'Promised', value: c(promised)), Figure(label: 'Paid', value: c(paid), tint: Tint.teal), Figure(label: 'Still to come', value: c((promised - paid) < 0 ? 0 : promised - paid), tint: promised > paid ? Tint.amber : Tint.ink), Figure(label: 'Students', value: '${students.length}')]),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (a.anywhere('sponsor_pays', 'split') && sp['closed'] != 1) FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.add, size: 18), label: const Text('Record their payment'), onPressed: () => splitSponsorPayment(context, sponsor: id)),
                    OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 46)), icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Statement as PDF'), onPressed: () async {
                      final head = await letterhead(context);
                      final bytes = await tablePdf(head: head, title: 'Sponsor statement: ${sp['name']}', subtitle: 'Promised ${c(promised)}, paid ${c(paid)}', heads: const ['Student', 'Paid', 'Awards'], rows: [for (final x in students) ['${x['name']}', c(asInt(x['paid'])), '${asInt(x['awards'])}']], sums: ['${students.length} students', c(students.fold<int>(0, (t, x) => t + asInt(x['paid']))), ''], footer: ['Payments received: ${pays.length}. Money shared out over students: ${c(asInt(d['shared']))}.']);
                      if (context.mounted) await saveFile(context, title: 'Save the statement', name: 'sponsor-${sp['name']}.pdf', bytes: bytes, said: 'Statement saved as a PDF.');
                    }),
                  ]),
                  Group(title: 'Students', top: 18, empty: 'No students are supported yet.', children: [for (final x in students) Item(icon: Icons.person_outline, title: '${x['name']}', meta: '${asInt(x['awards'])} awards', right: c(asInt(x['paid'])))]),
                  Group(title: 'Payments', top: 18, empty: 'They have not paid yet.', children: [for (final p in pays) Item(icon: Icons.payments_outlined, title: c(asInt(p['amount'])), meta: '${dayText(asInt(p['day']))} · ${methodNames[asInt(p['method']).clamp(0, 5)]}${p['reference'] != null ? ' · ${p['reference']}' : ''}')]),
                  Group(title: 'Awards', top: 18, empty: 'No awards are linked to this sponsor.', children: [for (final w in awards) Item(icon: Icons.volunteer_activism_outlined, tint: w['approved'] == true && w['ended'] != true ? Tint.teal : Tint.muted, title: '${w['studentName']}', meta: '${waiverKinds[asInt(w['kind']).clamp(0, 4)]} · ${w['percent'] != null ? '${w['percent']}%' : c(asInt(w['amount']))}${w['line'] != null ? ' of ${w['line']}' : ''}${w['approved'] == true ? '' : ' · waiting for approval'}')]),
                ]);
              },
            ),
          ],
        );
      },
    );
  }
}

// ---- a sponsor's payment shared over students ----

class SponsorPaymentsTab extends StatelessWidget {
  const SponsorPaymentsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'sponsor_pays', 'sponsors'},
      query: (db, s) => db.select('SELECT p.*, sp.name AS spname, (SELECT count(*) FROM payments x WHERE x.source = p.id) AS shares FROM sponsor_pays p JOIN sponsors sp ON sp.id = p.sponsor ORDER BY p.day DESC LIMIT 500'),
      builder: (context, rows) => FinList(
        id: 'fin-sponsor-pays',
        what: 'payments',
        rows: rows,
        text: (r) => '${r['spname']} ${r['reference'] ?? ''}',
        empty: const EmptyPage(icon: Icons.payments_outlined, title: 'No sponsor payments yet', body: 'When a sponsor pays for many students at once, record it here and share it out over them.'),
        item: (context, r) => Item(icon: Icons.volunteer_activism_outlined, title: '${r['spname']} · ${s.cash(r['amount'] as int?)}', meta: '${dayText(r['day'] as int?)} · ${methodNames[((r['method'] as int?) ?? 0).clamp(0, 5)]}${r['reference'] != null ? ' · ${r['reference']}' : ''} · shared over ${r['shares']} students'),
      ),
    );
  }
}

/// One payment from a sponsor for many students, split over them in one entry: the shares must add up to the whole.
Future<void> splitSponsorPayment(BuildContext context, {String? sponsor}) async {
  final s = School.of(context);
  if (s.db.select('SELECT id FROM sponsors WHERE closed = 0').isEmpty) return done('Add a sponsor first.');
  await go(context, SponsorSplitPage(sponsor: sponsor));
}

class SponsorSplitPage extends StatefulWidget {
  const SponsorSplitPage({super.key, this.sponsor});
  final String? sponsor;
  @override
  State<SponsorSplitPage> createState() => _SponsorSplitPageState();
}

class _SponsorSplitPageState extends State<SponsorSplitPage> {
  late String _sponsor = widget.sponsor ?? hexOf(School.maybeOf(context)?.db.first('SELECT id FROM sponsors WHERE closed = 0 ORDER BY name')?['id']);
  String _method = '2', _account = '';
  int _day = _midnight(_now());
  final _amount = TextEditingController(), _reference = TextEditingController();
  final _who = <StudentHit>[];
  final _shares = <String, TextEditingController>{};
  bool _custom = false;

  int get _total => centsFrom(_amount.text) ?? 0;

  /// Equal shares: the cents that do not divide go one each to the first students, so the shares add up exactly.
  void _equal() {
    if (_who.isEmpty) return;
    final base = _total ~/ _who.length, extra = _total % _who.length;
    for (final (i, h) in _who.indexed) {
      _shares.putIfAbsent(h.id, () => TextEditingController()).text = plainMoney(base + (i < extra ? 1 : 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context), c = s.cash;
    final sponsors = s.db.select('SELECT id, name FROM sponsors WHERE closed = 0 ORDER BY name');
    final given = _who.fold<int>(0, (t, h) => t + (centsFrom(_shares[h.id]?.text) ?? 0));
    final needRef = _method == '2' || _method == '3';
    final ready = _total > 0 && _who.isNotEmpty && given == _total && (!needRef || _reference.text.trim().isNotEmpty);
    return Scaffold(
      appBar: AppBar(leadingWidth: 68, leading: const Padding(padding: EdgeInsets.only(left: 14), child: Center(child: BackSquare())), title: Text('A sponsor\'s payment', style: Ex.heading(size: 17))),
      body: SectionPage(children: [
        const Explain('One payment from a sponsor for several students. Choose the students and how it is shared; each student gets their share as a payment of their own, with its own receipt. The shares must add up to the whole.'),
        Field(label: 'Sponsor', child: DropdownButtonFormField<String>(initialValue: _sponsor, isExpanded: true, decoration: box(), items: [for (final r in sponsors) DropdownMenuItem(value: hexOf(r['id']), child: Text('${r['name']}'))], onChanged: (v) => setState(() => _sponsor = v ?? _sponsor))),
        Field(label: 'Amount received', child: TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(prefix: s.currency, hint: '0'), onChanged: (_) => setState(() { if (!_custom) _equal(); }))),
        Field(label: 'How it was paid', child: Wrap(spacing: 8, runSpacing: 8, children: [for (final (v, w) in methodOptions()) Toggle(w, on: _method == v, onTap: () => setState(() => _method = v))])),
        Field(label: 'Into which account', child: DropdownButtonFormField<String>(initialValue: _account, decoration: box(), items: [for (final (v, w) in accountOptions(s.db)) DropdownMenuItem(value: v, child: Text(w))], onChanged: (v) => setState(() => _account = v ?? ''))),
        Field(label: 'Reference', hint: needRef ? 'Needed for a bank deposit or a cheque' : null, child: TextField(controller: _reference, decoration: box(), onChanged: (_) => setState(() {}))),
        Field(label: 'Date', child: OutlinedButton.icon(icon: const Icon(Icons.calendar_today_outlined, size: 18), label: Text(dayText(_day)), onPressed: () async {
          final d = await showDatePicker(context: context, initialDate: DateTime.fromMillisecondsSinceEpoch(_day, isUtc: true), firstDate: DateTime(2000), lastDate: DateTime.now());
          if (d != null) setState(() => _day = dayOfMs(d));
        })),
        Group(
          title: 'Students',
          count: _who.length,
          top: 8,
          empty: 'Add the students this payment is for.',
          trailing: tipButton('Add a student', LucideIcons.userPlus, () async {
            final h = await pickStudent(context, title: 'Add a student', exclude: {for (final x in _who) x.id});
            if (h != null) setState(() { _who.add(h); if (!_custom) _equal(); });
          }),
          children: [
            for (final h in _who)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(children: [
                  Expanded(child: Text('${h.name}\n${h.line}', style: Ex.text(size: 14, height: 1.3))),
                  SizedBox(width: 130, child: TextField(controller: _shares.putIfAbsent(h.id, () => TextEditingController()), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: 'Share'), onChanged: (_) => setState(() => _custom = true))),
                  tipButton('Take out', Icons.close, () => setState(() { _who.remove(h); _shares.remove(h.id); if (!_custom) _equal(); })),
                ]),
              ),
          ],
        ),
        Row(children: [
          OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)), onPressed: _who.isEmpty ? null : () => setState(() { _custom = false; _equal(); }), child: const Text('Share equally')),
          const Spacer(),
          Flexible(child: Text(_total == 0 ? '' : 'Shared ${c(given)} of ${c(_total)}${given == _total ? '' : ', ${c((_total - given).abs())} ${given < _total ? 'left to share' : 'too much'}'}', style: Ex.text(size: 13, color: given == _total ? Ex.tealInk : Ex.redInk, weight: FontWeight.w600), textAlign: TextAlign.end)),
        ]),
        SheetButtons(
          primary: 'Record and share out',
          onPrimary: !ready
              ? null
              : () async {
                  final name = s.db.first('SELECT name FROM sponsors WHERE id = ?', [bytesOf(_sponsor)])?['name'];
                  if (!await sure(context, title: 'Record ${c(_total)}?', body: '$name paid ${c(_total)} for ${_who.length} students, by ${methodNames[int.parse(_method)].toLowerCase()}. Each student gets their share as a payment.', yes: 'Record')) return;
                  final shares = [for (final h in _who) SponsorPaysSplit_SharesItem(id: newId(), student: bytesOf(h.id), amount: Int64(centsFrom(_shares[h.id]!.text)!))];
                  s.sync.act('sponsor_pays', 'split', SponsorPaysSplit(id: newId(), sponsor: bytesOf(_sponsor), amount: Int64(_total), method: Int64(int.parse(_method)), account: _account.isEmpty ? null : bytesOf(_account), day: Int64(_day), reference: _reference.text.trim().isEmpty ? null : _reference.text.trim(), shares: shares), what: 'Recorded ${c(_total)} from $name and shared it out');
                  if (context.mounted) Navigator.of(context).pop();
                  done('Recorded and shared out.', offline: !s.sync.online);
                },
        ),
      ]),
    );
  }
}
