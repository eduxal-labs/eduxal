// Stage 4b, Charges: damage or loss reported on a case or directly, shared between the students responsible
// in whole cents, approved by someone other than the reporter, and only then billed to guardians. Waiving,
// reducing or cancelling needs a reason and is a linked reversal; nothing is edited.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/person_row.dart';
import '../ui/scope.dart';
import 'care_logic.dart';
import 'office.dart' show AreaSummary;
import 'office_a_common.dart' show PlusButton;
import 'office_b_common.dart';
import '../ui/select_field.dart';
import 'records_words.dart';

AreaSummary chargesSummary(SchoolCtx s) {
  final waiting = s.db.count('SELECT count(*) FROM damages WHERE state = 0');
  return AreaSummary(waiting == 0 ? 'Nothing waiting for approval' : '${plural(waiting, 'charge')} to approve', s.access.anywhere('damages', 'approve') ? waiting : 0);
}

/// Approving a charge (invoices to the guardians), for the page and for several at once.
void approveChargeNow(SchoolCtx s, List<int> id) {
  final now = DateTime.now().millisecondsSinceEpoch;
  s.sync.act('damages', 'approve', DamagesApprove(id: id), what: 'Approved a charge', local: (l) => upd(l, s.db, 'damages', {'id': id, 'state': 1, 'approver': s.meBytes, 'approved': now, 'updated': now}));
}

/// The Charges area: those waiting for approval first, then approved ones.
class ChargesArea extends StatelessWidget {
  const ChargesArea({super.key});

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<List<Map<String, Object?>>>(
      tables: const {'damages', 'shares'},
      query: (db, s) => db.select('SELECT d.*, (SELECT count(*) FROM shares h WHERE h.damage = d.id) AS people FROM damages d ORDER BY d.state, d.created DESC'),
      builder: (context, rows) {
        Item row(Map<String, Object?> d) => Item(
          icon: Icons.rule_outlined,
          tint: d['state'] == 0 ? Tint.amber : d['state'] == 1 ? Tint.teal : Tint.muted,
          title: '${d['label']}',
          meta: '${d['state'] == 0 ? 'Waiting for approval' : d['state'] == 1 ? 'Approved' : 'Cancelled'} · ${damageKinds[((d['kind'] as int?) ?? 4).clamp(0, 4)]} · ${d['loss'] == 1 ? 'lost' : 'damaged'} · ${plural((d['people'] as int?) ?? 0, 'student')}${d['fix'] == 1 ? ' · repaired' : d['fix'] == 2 ? ' · replaced' : ''}',
          right: s.cash((d['cost'] as int?) ?? 0),
          chevron: true,
          onTap: () => go(context, ChargePage(id: d['id'] as List<int>)),
        );
        return AreaPage(
          title: 'Charges',
          action: s.access.anywhere('damages', 'report') ? 'Report' : null,
          onAction: () => go(context, const DamageFormPage()),
          make: const Make('damages'),
          children: [
            const SizedBox(height: 10),
            ManagedList<Map<String, Object?>>(
              id: 'charges',
              what: 'charges',
              specs: [
                const FilterSpec('state', 'State', [('0', 'Waiting for approval'), ('1', 'Approved'), ('2', 'Cancelled')]),
                FilterSpec('kind', 'Kind', [for (var i = 0; i < damageKinds.length; i++) ('$i', damageKinds[i])]),
                const FilterSpec('loss', 'Lost or damaged', [('1', 'Lost'), ('0', 'Damaged')]),
              ],
              rowsFor: (f) => [
                for (final d in rows)
                  if ((f['state'] == null || '${(d['state'] as int?) ?? 0}' == f['state']) &&
                      (f['kind'] == null || '${(d['kind'] as int?) ?? 4}' == f['kind']) &&
                      (f['loss'] == null || '${d['loss'] == 1 ? 1 : 0}' == f['loss']))
                    d,
              ],
              keyOf: (d) => hexOf(d['id']),
              actions: [
                if (s.access.anywhere('damages', 'approve'))
                  BulkAction<Map<String, Object?>>(
                    icon: Icons.check_circle_outline,
                    label: 'Approve',
                    done: 'approved',
                    reason: (d) => d['state'] != 0 ? 'not waiting for approval' : (sameId(d['staff'], s.meBytes) ? 'you reported it, someone else approves' : null),
                    ask: BulkAsk(title: 'Approve these charges?', yes: 'Approve', names: (d) => '${d['label']}'),
                    total: (rs) => s.cash(rs.fold<int>(0, (t, d) => t + ((d['cost'] as int?) ?? 0))),
                    run: (d) async {
                      approveChargeNow(s, d['id'] as List<int>);
                      return null;
                    },
                  ),
              ],
              empty: Group(title: 'Charges', empty: 'Nothing waiting. Tap + to report damage.', trailing: s.access.anywhere('damages', 'report') ? PlusButton(tooltip: 'Report damage', make: const Make('damages'), onPressed: () => go(context, const DamageFormPage())) : null, children: const []),
              builder: (context, rs, sel) => Group(
                title: 'Charges',
                trailing: s.access.anywhere('damages', 'report') ? PlusButton(tooltip: 'Report damage', make: const Make('damages'), onPressed: () => go(context, const DamageFormPage())) : null,
                children: [
                  for (final d in rs) SelectableItem(id: hexOf(d['id']), item: row(d)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Report damage or loss: what, the cost, the thing, and the shares.
class DamageFormPage extends StatefulWidget {
  const DamageFormPage({super.key, this.event, this.students = const []});
  final List<int>? event;
  final List<StudentHit> students;
  @override
  State<DamageFormPage> createState() => _DamageFormPageState();
}

class _DamageFormPageState extends State<DamageFormPage> {
  final label = TextEditingController(), what = TextEditingController(), cost = TextEditingController();
  late final List<StudentHit> who = [...widget.students];
  final shares = <String, TextEditingController>{};
  int kind = 4;
  ({String id, String name})? thing;
  bool lost = false, saved = false, custom = false;

  @override
  void dispose() {
    for (final c in [label, what, cost, ...shares.values]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get total => parseCents(cost.text);
  List<int> get amounts {
    final t = total;
    if (t == null) return const [];
    if (!custom) return evenShares(t, who.length);
    return [for (final w in who) parseCents(shares[w.id]?.text ?? '') ?? 0];
  }

  String? get problem => total == null || who.isEmpty ? null : sharesProblem(total!, amounts);
  bool get ok => label.text.trim().isNotEmpty && what.text.trim().isNotEmpty && total != null && problem == null && (kind == 4 || thing != null);

  void _save() {
    final s = School.of(context);
    final id = newId(), now = DateTime.now().millisecondsSinceEpoch, a = amounts;
    s.sync.act(
      'damages',
      'report',
      DamagesReport(id: id, event: widget.event, kind: Int64(kind), thing: kind == 4 ? null : bytesOf(thing!.id), label: label.text.trim(), what: what.text.trim(), cost: Int64(total!), loss: Int64(lost ? 1 : 0), students: [for (final w in who) bytesOf(w.id)], amounts: [for (final x in a) Int64(x)]),
      what: 'Reported damage: ${label.text.trim()}',
      local: (l) {
        l.put('damages', {'id': id, 'event': widget.event, 'kind': kind, 'thing': kind == 4 ? null : bytesOf(thing!.id), 'label': label.text.trim(), 'what': what.text.trim(), 'cost': total, 'loss': lost ? 1 : 0, 'state': 0, 'staff': s.meBytes, 'created': now, 'updated': now});
        for (var i = 0; i < who.length; i++) {
          l.put('shares', {'damage': id, 'student': bytesOf(who[i].id), 'amount': a[i], 'created': now});
        }
      },
    );
    setState(() => saved = true);
    done('Reported. Nobody is billed until it is approved.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final a = amounts;
    return LeaveGuard(
      dirty: !saved && (label.text.isNotEmpty || what.text.isNotEmpty),
      child: DrillPage(
        title: 'Report damage',
        subtitle: 'Nobody is billed until someone else approves it',
        action: 'Report',
        onAction: ok ? _save : null,
        children: [
          const SizedBox(height: 14),
          FormWidth(
            children: [
              Field(label: 'Kind', child: Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < damageKinds.length; i++) Toggle(damageKinds[i], on: kind == i, onTap: () => setState(() {
                kind = i;
                thing = null;
              }))])),
              if (kind != 4)
                Field(
                  label: damageKinds[kind],
                  child: PickField(
                    value: thing?.name,
                    placeholder: 'Choose from the records',
                    icon: Icons.search,
                    onTap: () async {
                      final t = await pickThing(context, kind);
                      if (t != null) {
                        setState(() => thing = t);
                        if (label.text.trim().isEmpty) label.text = t.name;
                      }
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: WordSelect(label: 'Item', value: label.text.isEmpty ? null : label.text, options: damageItems, used: used(s.db, 'damages', 'label'), onChanged: (v) => setState(() => label.text = v ?? '')),
              ),
              Field(label: 'What happened', child: TextField(controller: what, minLines: 2, maxLines: 5, decoration: box(hint: 'How it was damaged or lost'), onChanged: (_) => setState(() {}))),
              Field(label: 'Cost', child: TextField(controller: cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: s.cash(0)), onChanged: (_) => setState(() {}))),
              Field(label: 'Is it', child: Wrap(spacing: 8, children: [Toggle('Damaged', on: !lost, onTap: () => setState(() => lost = false)), Toggle('Lost', on: lost, onTap: () => setState(() => lost = true))])),
              Group(
                title: 'Who pays',
                top: 8,
                empty: 'Nobody yet. Tap + to add the students responsible.',
                trailing: PlusButton(
                  tooltip: 'Add a student',
                  onPressed: () async {
                    final h = await pickStudent(context, exclude: {for (final w in who) w.id});
                    if (h != null) setState(() => who.add(h));
                  },
                ),
                children: [
                  for (var i = 0; i < who.length; i++)
                    Item(
                      icon: Icons.person_outline,
                      leading: PersonPhoto(kind: PersonKind.student, id: who[i].id, name: who[i].name, size: 36),
                      title: who[i].name,
                      meta: who[i].line,
                      right: total == null ? null : s.cash(i < a.length ? a[i] : 0),
                      trailing: IconButton(tooltip: 'Remove', onPressed: () => setState(() => who.removeAt(i)), icon: const Icon(Icons.close, size: 18)),
                    ),
                ],
              ),
              if (who.length > 1) Wrap(spacing: 8, children: [Toggle('Even', on: !custom, onTap: () => setState(() => custom = false)), Toggle('Own shares', on: custom, onTap: () => setState(() => custom = true))]),
              if (custom)
                for (final w in who) Field(label: w.name, child: TextField(controller: shares.putIfAbsent(w.id, TextEditingController.new), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: '0.00'), onChanged: (_) => setState(() {}))),
              if (problem != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(problem!)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Things a charge can be about, from the school's equipment, library and stock records: 0 lab equipment, 1 library copy, 2 boarding item, 3 stock item.
List<({String id, String name})> thingsOf(Db db, int kind, [String q = '', bool anyCategory = false]) {
  final like = '%${q.trim().toLowerCase()}%';
  final rows = switch (kind) {
    1 => db.hasTable('copies') ? db.select("SELECT c.id, b.title || ' ' || c.code AS name FROM copies c JOIN books b ON b.id = c.book WHERE lower(b.title || ' ' || c.code) LIKE ? ORDER BY name LIMIT 60", [like]) : const <Map<String, Object?>>[],
    3 => db.hasTable('stock') ? db.select("SELECT id, name FROM stock WHERE archived = 0 AND lower(name) LIKE ? ORDER BY name LIMIT 60", [like]) : const <Map<String, Object?>>[],
    _ => db.hasTable('assets') ? db.select("SELECT id, name || ' ' || tag AS name FROM assets WHERE status != 4 AND lower(name || ' ' || tag || ' ' || category) LIKE ? AND (? = 1 OR lower(category) LIKE ?) ORDER BY name LIMIT 60", [like, anyCategory ? 1 : 0, kind == 2 ? 'board%' : 'lab%']) : const <Map<String, Object?>>[],
  };
  return [for (final r in rows) (id: hexOf(r['id']), name: '${r['name']}')];
}

Future<({String id, String name})?> pickThing(BuildContext context, int kind) {
  final s = School.of(context);
  return sheet<({String id, String name})>(
    context,
    title: damageKinds[kind],
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final all = thingsOf(s.db, kind);
        final rows = all.isEmpty && kind != 3 && kind != 1 ? thingsOf(s.db, kind, '', true) : all;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rows.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('Nothing recorded yet.'))),
            for (final t in rows) Choice(title: t.name, selected: false, onTap: () => Navigator.of(c).pop(t)),
          ],
        );
      },
    ),
  );
}

/// One charge: shares and what each still owes, approving, reversals, repairs and replacement.
class ChargePage extends StatelessWidget {
  const ChargePage({super.key, required this.id});
  final List<int> id;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(Map<String, Object?>?, List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'damages', 'shares', 'reversals', 'students', 'invoices'},
      query: (db, s) => (
        db.first('SELECT * FROM damages WHERE id = ?', [id]),
        db.select('SELECT h.*, st.name AS sname, (SELECT coalesce(sum(r.amount), 0) FROM reversals r WHERE r.damage = h.damage AND r.student = h.student) AS undone FROM shares h JOIN students st ON st.id = h.student WHERE h.damage = ? ORDER BY st.name', [id]),
        db.select('SELECT r.*, st.name AS sname FROM reversals r JOIN students st ON st.id = r.student WHERE r.damage = ? ORDER BY r.created', [id]),
      ),
      builder: (context, v) {
        final (d, shares, reversals) = v;
        if (d == null) return const DrillPage(title: 'Charge', children: [Padding(padding: EdgeInsets.all(24), child: Text('This charge is no longer here.'))]);
        final waiting = d['state'] == 0, approved = d['state'] == 1;
        final mine = sameId(d['staff'], s.meBytes);
        final canApprove = waiting && s.access.anywhere('damages', 'approve') && !mine;
        return DrillPage(
          title: '${d['label']}',
          subtitle: '${damageKinds[((d['kind'] as int?) ?? 4).clamp(0, 4)]} · ${d['loss'] == 1 ? 'lost' : 'damaged'} · ${s.cash((d['cost'] as int?) ?? 0)}',
          action: canApprove ? 'Approve' : null,
          onAction: () => _approve(context, d),
          children: [
            const SizedBox(height: 10),
            Item(icon: Icons.rule_outlined, tint: waiting ? Tint.amber : approved ? Tint.teal : Tint.muted, title: waiting ? 'Waiting for approval' : approved ? 'Approved and billed' : 'Cancelled', meta: '${d['what']}'),
            if (waiting && mine) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Someone else must approve a charge you reported.')),
            Group(
              title: 'Shares',
              empty: 'Nobody is charged. The item is recorded as ${d['loss'] == 1 ? 'lost' : 'damaged'}.',
              children: [
                for (final h in shares)
                  Item(
                    icon: Icons.person_outline,
                    leading: PersonPhoto(kind: PersonKind.student, id: hexOf(h['student']), name: '${h['sname']}', size: 36),
                    tint: ((h['amount'] as int) - (h['undone'] as int)) <= 0 ? Tint.muted : Tint.ink,
                    title: '${h['sname']}',
                    meta: [
                      'Share ${s.cash(h['amount'] as int?)}',
                      if ((h['undone'] as int) > 0) 'less ${s.cash(h['undone'] as int?)}',
                      if (h['invoice'] != null) 'on an invoice',
                    ].join(' · '),
                    right: s.cash(((h['amount'] as int) - (h['undone'] as int))),
                    chevron: !(d['state'] == 2),
                    onTap: d['state'] == 2 || ((h['amount'] as int) - (h['undone'] as int)) <= 0 ? null : () => _share(context, d, h),
                  ),
              ],
            ),
            Group(title: 'Reversals', children: [for (final r in reversals) Item(icon: Icons.undo, leading: studentFace(r['student'], r['sname']), tint: Tint.muted, title: '${const ['Waived', 'Reduced', 'Cancelled'][((r['kind'] as int?) ?? 0).clamp(0, 2)]} · ${r['sname']}', meta: '${r['reason']}', right: s.cash(r['amount'] as int?))]),
            if (d['state'] != 2)
              Group(
                title: 'The item',
                children: [
                  if (s.access.anywhere('damages', 'fixed'))
                    Item(icon: Icons.check_circle_outline, tint: d['fix'] == null ? Tint.muted : Tint.teal, title: d['fix'] == 1 ? 'Repaired' : d['fix'] == 2 ? 'Replaced' : 'Not repaired or replaced', action: d['fix'] == null ? 'Fixed' : null, onAction: () => _fixed(context, d)),
                  if (s.access.anywhere('damages', 'replace') && d['purchase'] == null)
                    Item(icon: Icons.archive_outlined, tint: Tint.muted, title: 'Ask to buy a replacement', action: 'Ask', onAction: () => _replace(context, d))
                  else if (d['purchase'] != null)
                    const Item(icon: Icons.archive_outlined, tint: Tint.teal, title: 'Replacement asked in finance'),
                ],
              ),
            if (d['state'] != 2 && s.access.anywhere('damages', 'cancel'))
              Item(
                icon: Icons.close,
                tint: Tint.red,
                title: 'Cancel this charge',
                action: 'Cancel',
                danger: true,
                onAction: () => _reason(
                  context,
                  'Cancel this charge',
                  (why) => s.sync.act('damages', 'cancel', DamagesCancel(id: id, reason: why), what: 'Cancelled a charge', local: (l) => waiting ? upd(l, s.db, 'damages', {'id': id, 'state': 2, 'updated': DateTime.now().millisecondsSinceEpoch}) : null),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _approve(BuildContext context, Map<String, Object?> d) async {
    final s = School.of(context);
    final n = s.db.count('SELECT count(*) FROM shares WHERE damage = ?', [id]);
    final ok = await confirm(context, title: 'Approve this charge?', body: n == 0 ? 'Nobody is billed.' : 'Each of the $n guardians gets an invoice now and a notice on their phone.', yes: 'Approve');
    if (!ok) return;
    approveChargeNow(s, id);
  }

  Future<void> _share(BuildContext context, Map<String, Object?> d, Map<String, Object?> h) {
    final s = School.of(context);
    final left = (h['amount'] as int) - (h['undone'] as int);
    final amount = TextEditingController();
    final why = TextEditingController();
    return sheet<void>(
      context,
      title: '${h['sname']} · owes ${s.cash(left)}',
      builder: (x) => StatefulBuilder(
        builder: (x, set) {
          final cents = parseCents(amount.text);
          final reduceOk = cents != null && cents <= left && why.text.trim().isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: WordSelect(label: 'Reason', value: why.text.isEmpty ? null : why.text, options: waiverReasons, onChanged: (v) => set(() => why.text = v ?? '')),
              ),
              Field(label: 'Take off', hint: 'Leave empty to waive all of it', child: TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: s.cash(left)), onChanged: (_) => set(() {}))),
              SheetButtons(
                primary: amount.text.trim().isEmpty ? 'Waive' : 'Reduce',
                onPrimary: why.text.trim().isEmpty || (amount.text.trim().isNotEmpty && !reduceOk)
                    ? () {}
                    : () {
                        final r = newId(), now = DateTime.now().millisecondsSinceEpoch;
                        final take = amount.text.trim().isEmpty ? left : cents!;
                        final row = {'id': r, 'damage': id, 'student': h['student'], 'kind': amount.text.trim().isEmpty ? 0 : 1, 'amount': take, 'reason': why.text.trim(), 'staff': s.meBytes, 'created': now};
                        if (amount.text.trim().isEmpty) {
                          s.sync.act('damages', 'waive', DamagesWaive(id: id, student: h['student'] as List<int>, reason: why.text.trim()), what: 'Waived a share', local: (l) => l.put('reversals', row));
                        } else {
                          s.sync.act('damages', 'reduce', DamagesReduce(id: id, student: h['student'] as List<int>, amount: Int64(take), reason: why.text.trim()), what: 'Reduced a share', local: (l) => l.put('reversals', row));
                        }
                        Navigator.of(x).pop();
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _reason(BuildContext context, String title, void Function(String why) go) {
    final why = TextEditingController();
    return sheet<void>(
      context,
      title: title,
      builder: (x) => StatefulBuilder(
        builder: (x, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: WordSelect(label: 'Reason', value: why.text.isEmpty ? null : why.text, options: waiverReasons, onChanged: (v) => set(() => why.text = v ?? '')),
            ),
            SheetButtons(
              primary: 'Cancel it',
              danger: true,
              onPrimary: why.text.trim().isEmpty
                  ? null
                  : () {
                      go(why.text.trim());
                      Navigator.of(x).pop();
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fixed(BuildContext context, Map<String, Object?> d) {
    final s = School.of(context);
    return sheet<void>(
      context,
      title: 'The item is',
      builder: (x) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (n, w) in const [(1, 'Repaired'), (2, 'Replaced')])
            Choice(title: w, selected: false, onTap: () {
              s.sync.act('damages', 'fixed', DamagesFixed(id: id, fix: Int64(n)), what: 'Marked the item $w', local: (l) => upd(l, s.db, 'damages', {'id': id, 'fix': n, 'updated': DateTime.now().millisecondsSinceEpoch}));
              Navigator.of(x).pop();
            }),
        ],
      ),
    );
  }

  Future<void> _replace(BuildContext context, Map<String, Object?> d) {
    final s = School.of(context);
    final qty = TextEditingController(text: '1'), price = TextEditingController();
    return sheet<void>(
      context,
      title: 'Ask to replace',
      builder: (x) => StatefulBuilder(
        builder: (x, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Field(label: 'How many', child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: box(hint: '1'), onChanged: (_) => set(() {}))),
            Field(label: 'Price each', child: TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: '0.00'), onChanged: (_) => set(() {}))),
            SheetButtons(
              primary: 'Ask',
              onPrimary: () {
                final q = int.tryParse(qty.text.trim()), p = parseCents(price.text);
                if (q == null || q < 1 || p == null) return;
                s.sync.act('damages', 'replace', DamagesReplace(id: id, qty: Int64(q), price: Int64(p)), what: 'Asked finance for a replacement', local: (l) => upd(l, s.db, 'damages', {'id': id, 'updated': DateTime.now().millisecondsSinceEpoch}));
                Navigator.of(x).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
