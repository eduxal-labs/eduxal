// Stage 4b, Health: a full sick-bay visit, medicine given from the dispensary's stock (with an allergy
// warning), restocking, and the dispensary reports. Details are for dispensary staff and the student's own
// family; everyone else is shown only that a student is resting or away (the school sends them nothing more).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/lists.dart';
import '../ui/scope.dart';
import '../ui/select_field.dart';
import 'care_logic.dart';
import 'records_data.dart' show kindDispensary;
import 'records_words.dart';
import 'finance_data.dart' show purchaseStep;
import 'office_b_common.dart';
import 'office_health.dart' show Outcome;

/// Who may use the dispensary: gives medicine or records full visits.
bool canDispense(SchoolCtx s) => s.access.anywhere('doses', 'give') || s.access.anywhere('visits', 'record');

/// A full visit: complaint, what was found (temperature and the like), what was done, rest, home or referred, follow-up, guardian told.
class CareVisitPage extends StatefulWidget {
  const CareVisitPage({super.key});
  @override
  State<CareVisitPage> createState() => _CareVisitPageState();
}

class _CareVisitPageState extends State<CareVisitPage> {
  StudentHit? student;
  final complaint = TextEditingController(), obs = TextEditingController(), temp = TextEditingController(), done_ = TextEditingController();
  int outcome = Outcome.resting;
  DateTime? follow;
  bool told = false, saved = false;

  @override
  void dispose() {
    for (final c in [complaint, obs, temp, done_]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get tenths {
    final t = double.tryParse(temp.text.trim());
    return t == null ? null : (t * 10).round();
  }

  bool get tempOk => temp.text.trim().isEmpty || (tenths != null && tenths! >= 300 && tenths! <= 450);
  bool get dirty => !saved && (student != null || complaint.text.isNotEmpty);
  bool get ok => student != null && complaint.text.trim().isNotEmpty && tempOk;

  void _save() {
    final s = School.of(context);
    final st = student!;
    final id = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    s.sync.act(
      'visits',
      'record',
      VisitsRecord(
        id: id,
        student: bytesOf(st.id),
        complaint: complaint.text.trim(),
        obs: opt(obs),
        temp: tenths == null ? null : Int64(tenths!),
        treatment: opt(done_),
        outcome: Int64(outcome),
        follow: follow == null ? null : Int64(follow!.millisecondsSinceEpoch),
        time: Int64(now),
      ),
      what: 'Recorded a visit for ${st.name}',
      local: (l) => l.put('visits', {
        'id': id,
        'student': bytesOf(st.id),
        'complaint': complaint.text.trim(),
        'obs': opt(obs),
        'temp': tenths,
        'treatment': opt(done_),
        'outcome': outcome,
        'follow': follow?.millisecondsSinceEpoch,
        'staff': s.meBytes,
        'time': now,
        'notified': outcome == Outcome.home ? now : null,
        'updated': now,
      }),
    );
    if (told && outcome != Outcome.home) {
      s.sync.act('visits', 'told', VisitsTold(id: id), what: 'Noted that guardians were told', local: (l) => upd(l, s.db, 'visits', {'id': id, 'notified': now, 'updated': now}));
    }
    setState(() => saved = true);
    done('Visit saved.', offline: !s.sync.online);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? Navigator.of(context).maybePop() : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final known = student == null ? const <Map<String, Object?>>[] : s.db.select('SELECT * FROM conditions WHERE student = ? ORDER BY severity DESC', [bytesOf(student!.id)]);
    return LeaveGuard(
      dirty: dirty,
      child: DrillPage(
        title: 'Record a visit',
        subtitle: 'Only dispensary staff and the student\'s guardians see this',
        action: 'Save',
        onAction: ok ? _save : null,
        rail: [
          if (known.isNotEmpty)
            Narrow(
              child: Group(
                title: 'On record',
                top: isWide(context) ? 0 : 22,
                children: [for (final c in known) Item(icon: c['kind'] == 0 ? Icons.warning_amber_rounded : Icons.healing_outlined, tint: c['kind'] == 0 ? Tint.red : Tint.amber, title: '${c['name']}', meta: c['kind'] == 0 ? 'Allergy' : 'Condition')],
              ),
            ),
        ],
        children: [
          const SizedBox(height: 14),
          FormWidth(
            children: [
              Field(
                label: 'Student',
                child: PickField(
                  value: student == null ? null : '${student!.name} · ${student!.line}',
                  placeholder: 'Choose a student',
                  icon: Icons.search,
                  onTap: () async {
                    final h = await pickStudent(context);
                    if (h != null) setState(() => student = h);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: WordSelect(label: 'Complaint', value: complaint.text.isEmpty ? null : complaint.text, options: complaintWords, used: used(s.db, 'visits', 'complaint'), onChanged: (v) => setState(() => complaint.text = v ?? '')),
              ),
              Field(label: 'Temperature', hint: 'Degrees, for example 38.5', child: ExTextField(controller: temp, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: '36.8'), onChanged: (_) => setState(() {}))),
              if (!tempOk) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Between 30 and 45 degrees.')),
              Field(label: 'Seen', child: ExTextField(controller: obs, minLines: 2, maxLines: 4, decoration: box(hint: 'Pulse, rash, anything you saw'))),
              Field(label: 'Done', child: ExTextField(controller: done_, minLines: 2, maxLines: 4, decoration: box(hint: 'What was done'))),
              Field(
                label: 'Now',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Toggle('Rest', on: outcome == Outcome.resting, onTap: () => setState(() => outcome = Outcome.resting)),
                    Toggle('Class', on: outcome == Outcome.back, onTap: () => setState(() => outcome = Outcome.back)),
                    Toggle('Home', on: outcome == Outcome.home, onTap: () => setState(() => outcome = Outcome.home)),
                    Toggle('Hospital', on: outcome == Outcome.hospital, onTap: () => setState(() => outcome = Outcome.hospital)),
                  ],
                ),
              ),
              Field(
                label: 'Follow-up',
                child: PickField(
                  value: follow == null ? null : shortDate(follow!.millisecondsSinceEpoch),
                  placeholder: 'No date',
                  icon: Icons.event,
                  onTapAt: (box) async {
                    final d = await pickDate(box, title: 'Follow-up', initial: follow ?? DateTime.now().add(const Duration(days: 1)), first: DateTime.now(), last: DateTime.now().add(const Duration(days: 365)));
                    if (d != null) setState(() => follow = d);
                  },
                ),
              ),
              if (outcome != Outcome.home)
                Field(label: 'Guardian', child: Toggle('Told', on: told, onTap: () => setState(() => told = !told))),
              if (outcome == Outcome.home) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Guardians are told now.')),
            ],
          ),
        ],
      ),
    );
  }
}

/// Give medicine at a visit. An allergy match asks for a reason first; the school then takes it from
/// the dispensary stock (earliest expiry first, never expired, never more than there is).
Future<void> openGive(BuildContext context, Map<String, Object?> visit) {
  final s = School.of(context);
  final name = (visit['sname'] as String?) ?? '';
  return sheet<void>(
    context,
    title: 'Give medicine · $name',
    builder: (c) => GiveMedicine(
      choices: medicineChoices(s.db),
      conditions: s.db.select('SELECT * FROM conditions WHERE student = ?', [visit['student']]),
      onGive: (m, qty, dose, why) {
        final id = newId();
        final now = DateTime.now().millisecondsSinceEpoch;
        s.sync.act(
          'doses',
          'give',
          DosesGive(id: id, visit: visit['id'] as List<int>, item: m.id, name: m.name, qty: Int64(qty), dose: dose.isEmpty ? null : dose, override: why.isEmpty ? null : why),
          what: 'Gave ${m.name} to $name',
          local: (l) => l.put('doses', {'id': id, 'visit': visit['id'], 'student': visit['student'], 'item': m.id, 'name': m.name, 'qty': qty, 'dose': dose.isEmpty ? null : dose, 'cost': 0, 'override': why.isEmpty ? null : why, 'staff': s.meBytes, 'given': now}),
        );
        Navigator.of(c).pop();
        done('${m.name} given.', offline: !s.sync.online);
      },
    ),
  );
}

typedef Medicine = ({List<int> id, String name, int left});

/// Medicine the dispensary can give: items in a dispensary store (kind 4) with what is left that has not expired
/// (batches that have not passed their date, plus stock held without a batch). The school takes the same way.
List<Medicine> medicineChoices(Db db) {
  if (!db.hasTable('stock') || !db.hasTable('stores')) return const [];
  final now = DateTime.now().millisecondsSinceEpoch;
  return [
    for (final r in db.select(
      'SELECT s.id, s.name, s.balance, '
      '(SELECT coalesce(sum(b.qty), 0) FROM batches b WHERE b.item = s.id) AS batched, '
      '(SELECT coalesce(sum(b.qty), 0) FROM batches b WHERE b.item = s.id AND (b.expiry IS NULL OR b.expiry > ?)) AS good '
      'FROM stock s JOIN stores t ON t.id = s.store WHERE t.kind = 4 AND s.archived = 0 ORDER BY s.name',
      [now],
    ))
      (id: r['id'] as List<int>, name: '${r['name']}', left: ((r['good'] as int?) ?? 0) + (((r['balance'] as int?) ?? 0) - ((r['batched'] as int?) ?? 0)).clamp(0, 1 << 30)),
  ];
}

class GiveMedicine extends StatefulWidget {
  const GiveMedicine({super.key, required this.choices, required this.conditions, required this.onGive});
  final List<Medicine> choices;
  final List<Map<String, Object?>> conditions;
  final void Function(Medicine m, int qty, String dose, String reason) onGive;
  @override
  State<GiveMedicine> createState() => _GiveMedicineState();
}

class _GiveMedicineState extends State<GiveMedicine> {
  Medicine? pick;
  final qty = TextEditingController(text: '1'), dose = TextEditingController(), why = TextEditingController();

  @override
  void dispose() {
    for (final c in [qty, dose, why]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, Object?>? get allergy => pick == null ? null : allergyFor(widget.conditions, pick!.name);
  int? get n => int.tryParse(qty.text.trim());
  bool get ok => pick != null && n != null && n! > 0 && n! <= pick!.left && (allergy == null || why.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    if (widget.choices.isEmpty) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('No medicine in the dispensary stock yet.')));
    }
    final a = allergy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in widget.choices)
          Choice(title: m.name, meta: '${m.left} left', selected: pick == m, onTap: m.left <= 0 ? () {} : () => setState(() => pick = m)),
        if (a != null) Item(icon: Icons.warning_amber_rounded, tint: Tint.red, title: 'Allergy: ${a['name']}', meta: 'Give it only with a reason'),
        Field(
          label: 'How many',
          child: ExTextField(
            controller: qty,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: box(hint: '1').copyWith(errorText: pick != null && n != null && n! > pick!.left ? 'Only ${pick!.left} left' : null),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: WordSelect(label: 'Dose', value: dose.text.isEmpty ? null : dose.text, options: doseWords, allowOther: true, clearLabel: 'Not said', onChanged: (v) => setState(() => dose.text = v ?? '')),
        ),
        if (a != null) Field(label: 'Reason', child: ExTextField(controller: why, decoration: box(hint: 'Why it is safe'), onChanged: (_) => setState(() {}))),
        SheetButtons(primary: 'Give', onPrimary: ok ? () => widget.onGive(pick!, n!, dose.text.trim(), why.text.trim()) : () {}),
      ],
    );
  }
}

/// Asks finance to restock a medicine. From a stock row, [name] and [item] arrive filled in.
Future<void> openRestock(BuildContext context, {String? name, List<int>? item}) {
  final s = School.of(context);
  return sheet<void>(
    context,
    title: 'Restock',
    builder: (c) => _RestockSheet(
      known: medicineChoices(s.db),
      name: name,
      item: item,
      onAsk: (name, item, qty, price, why) {
        final id = newId();
        s.sync.act(
          'restocks',
          'ask',
          RestocksAsk(id: id, item: item, name: name, qty: Int64(qty), price: Int64(price), why: why.isEmpty ? null : why),
          what: 'Asked finance to restock $name',
          local: (l) => l.put('restocks', {'id': id, 'item': item, 'name': name, 'qty': qty, 'why': why.isEmpty ? null : why, 'staff': s.meBytes, 'created': DateTime.now().millisecondsSinceEpoch}),
        );
        Navigator.of(c).pop();
        done('Asked finance to restock $name.', offline: !s.sync.online);
      },
    ),
  );
}

class _RestockSheet extends StatefulWidget {
  const _RestockSheet({required this.onAsk, required this.known, this.name, this.item});
  final List<Medicine> known;
  final String? name;
  final List<int>? item;
  final void Function(String name, List<int>? item, int qty, int price, String why) onAsk;
  @override
  State<_RestockSheet> createState() => _RestockSheetState();
}

class _RestockSheetState extends State<_RestockSheet> {
  late final name = TextEditingController(text: widget.name ?? '');
  final qty = TextEditingController(), price = TextEditingController(), why = TextEditingController();
  late List<int>? item = widget.item;
  @override
  void dispose() {
    for (final c in [name, qty, price, why]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get n => int.tryParse(qty.text.trim());
  bool get ok => name.text.trim().isNotEmpty && (n ?? 0) > 0 && parseCents(price.text) != null;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.known.isNotEmpty)
        Field(
          label: 'In the dispensary',
          child: Wrap(spacing: 8, runSpacing: 8, children: [for (final m in widget.known) Toggle(m.name, on: item != null && sameId(item!, m.id), onTap: () => setState(() { item = m.id; name.text = m.name; }))]),
        ),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: WordSelect(
          label: 'Medicine',
          value: name.text.isEmpty ? null : name.text,
          options: itemNamesByKind[kindDispensary] ?? const [],
          used: [for (final m in widget.known) m.name],
          onChanged: (v) => setState(() {
            name.text = v ?? '';
            final m = widget.known.where((x) => x.name == v).firstOrNull;
            item = m?.id;
          }),
        ),
      ),
      Field(
        label: 'How many',
        child: ExTextField(
          controller: qty,
          keyboardType: TextInputType.number,
          decoration: box(hint: '50').copyWith(errorText: qty.text.trim().isNotEmpty && (n ?? 0) <= 0 ? 'A whole number above zero' : null),
          onChanged: (_) => setState(() {}),
        ),
      ),
      Field(
        label: 'Price each',
        child: ExTextField(
          controller: price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: box(hint: '5.00').copyWith(errorText: price.text.trim().isNotEmpty && parseCents(price.text) == null ? 'An amount above zero, like 5.00' : null),
          onChanged: (_) => setState(() {}),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: WordSelect(label: 'Why', value: why.text.isEmpty ? null : why.text, options: restockReasons, clearLabel: 'None', onChanged: (v) => setState(() => why.text = v ?? '')),
      ),
      SheetButtons(primary: 'Ask', onPrimary: ok ? () => widget.onAsk(name.text.trim(), item, n!, parseCents(price.text)!, why.text.trim()) : null),
    ],
  );
}

/// How urgent a medicine is: 0 out, 1 low, 2 expired or expiring within a month, 3 fine.
int stockRank({required int left, required int low, int? expiry, required int now}) {
  if (left <= 0) return 0;
  if (low > 0 && left <= low) return 1;
  if (expiry != null && expiry < now + 30 * 86400000) return 2;
  return 3;
}

/// Medicine in the dispensary store: what is left and good, the low mark and the soonest expiry; the ones needing
/// attention first (out, then low, then expiring), the rest by name.
List<Map<String, Object?>> dispensaryStock(Db db) {
  if (!db.hasTable('stock') || !db.hasTable('stores')) return const [];
  final now = DateTime.now().millisecondsSinceEpoch;
  final left = {for (final m in medicineChoices(db)) hexOf(m.id): m.left};
  final rows = [
    for (final r in db.select('SELECT s.id, s.name, s.unit, s.low, (SELECT min(b.expiry) FROM batches b WHERE b.item = s.id AND b.qty > 0 AND b.expiry IS NOT NULL) AS soon FROM stock s JOIN stores t ON t.id = s.store WHERE t.kind = 4 AND s.archived = 0 ORDER BY s.name'))
      {...r, 'left': left[hexOf(r['id'])] ?? 0},
  ];
  int rank(Map<String, Object?> r) => stockRank(left: (r['left'] as int?) ?? 0, low: (r['low'] as int?) ?? 0, expiry: r['soon'] as int?, now: now);
  for (final r in rows) {
    r['rank'] = rank(r);
  }
  rows.sort((a, b) => (a['rank'] as int) != (b['rank'] as int) ? (a['rank'] as int).compareTo(b['rank'] as int) : '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
  return rows;
}

/// Restock asks with who asked and where the purchase they became has got to.
List<Map<String, Object?>> restockAsks(Db db) {
  if (!db.hasTable('restocks')) return const [];
  final buys = db.hasTable('purchases');
  return db.select(
    'SELECT r.*, ${buys ? 'p.status AS pstatus' : 'NULL AS pstatus'}, (SELECT u.name FROM users u WHERE u.id = r.staff) AS who '
    'FROM restocks r ${buys ? 'LEFT JOIN purchases p ON p.id = r.purchase' : ''} ORDER BY r.created DESC LIMIT 50',
  );
}

/// The dispensary, in tabs: medicine given, stock, restock requests and the reports.
class DispensaryPage extends StatefulWidget {
  const DispensaryPage({super.key, this.tab = 'given'});
  final String tab;
  @override
  State<DispensaryPage> createState() => _DispensaryPageState();
}

const dispensaryTabs = [('given', 'Given'), ('stock', 'Stock'), ('requests', 'Requests'), ('reports', 'Reports')];

class _DispensaryPageState extends State<DispensaryPage> {
  late String tab = widget.tab;
  Period period = Period.month;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final canAsk = s.access.anywhere('restocks', 'ask');
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'doses', 'visits', 'restocks', 'purchases', 'users', 'students', 'terms', 'stock', 'batches', 'stores'},
      query: (db, s) => (
        db.select('SELECT d.*, st.name AS sname FROM doses d JOIN students st ON st.id = d.student ORDER BY d.given DESC LIMIT 40'),
        restockAsks(db),
        db.select('SELECT id, complaint, time, outcome FROM visits WHERE complaint IS NOT NULL'),
        db.select('SELECT given, cost, qty, name FROM doses'),
        db.select('SELECT name, starts, ends FROM terms'),
        dispensaryStock(db),
      ),
      builder: (context, v) {
        final (given, asks, visits, allDoses, terms, stock) = v;
        return AreaPage(
          title: 'Dispensary',
          action: canAsk && (tab == 'stock' || tab == 'requests') ? 'Restock' : null,
          onAction: () => openRestock(context),
          make: switch (tab) { 'stock' || 'requests' => const Make('restocks'), 'reports' => null, _ => const Make('doses') },
          tabs: Segments<String>(items: dispensaryTabs, value: tab, onChanged: (t) => setState(() => tab = t)),
          children: [
            TabBody(
              id: tab,
              child: switch (tab) {
                'stock' => _stockTab(context, s, stock, canAsk),
                'requests' => _requestsTab(s, asks),
                'reports' => _reportsTab(s, visits, allDoses, terms),
                _ => _givenTab(s, given),
              },
            ),
          ],
        );
      },
    );
  }

  Widget _givenTab(SchoolCtx s, List<Map<String, Object?>> given) => ManagedList<Map<String, Object?>>(
    id: 'medicine-given',
    what: 'doses',
    specs: [
      FilterSpec('medicine', 'Medicine', [for (final n in {for (final d in given) '${d['name']}'}.toList()..sort()) (n, n)]),
      const FilterSpec('why', 'Allergy', [('override', 'Given despite an allergy')]),
    ],
    rowsFor: (f) => [for (final d in given) if ((f['medicine'] == null || '${d['name']}' == f['medicine']) && (f['why'] == null || d['override'] != null)) d],
    keyOf: (d) => '${d['sname']}|${d['name']}|${d['given']}',
    empty: const Group(title: '', top: 12, empty: 'Nothing given yet. Open a visit and give medicine.', children: []),
    builder: (context, rows, sel) => Group(
      title: '',
      top: 12,
      children: [
        for (final d in rows)
          Item(
            icon: Icons.healing_outlined,
            leading: studentFace(d['student'], d['sname']),
            tint: d['override'] != null ? Tint.red : Tint.teal,
            title: '${d['name']} × ${d['qty']}',
            meta: [d['sname'], if (d['dose'] != null) d['dose'], shortDate(d['given'] as int?), if (d['override'] != null) 'allergy reason: ${d['override']}'].join(' · '),
            right: ((d['cost'] as int?) ?? 0) > 0 ? s.cash(d['cost'] as int?) : null,
          ),
      ],
    ),
  );

  Widget _stockTab(BuildContext context, SchoolCtx s, List<Map<String, Object?>> stock, bool canAsk) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final need = stock.where((m) => (m['rank'] as int) < 3).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (need > 0) Padding(padding: const EdgeInsets.only(top: 12), child: Note('$need ${need == 1 ? 'medicine needs' : 'medicines need'} attention.', tint: Tint.amber)),
        ManagedList<Map<String, Object?>>(
          id: 'medicine-stock',
          what: 'medicines',
          specs: [const FilterSpec('state', 'State', [('0', 'Out'), ('1', 'Low'), ('2', 'Expiring or expired'), ('ok', 'In order')])],
          rowsFor: (f) => [for (final m in stock) if (f['state'] == null || (f['state'] == 'ok' ? (m['rank'] as int) >= 3 : '${m['rank']}' == f['state'])) m],
          keyOf: (m) => hexOf(m['id']),
          empty: const Group(title: '', top: 12, empty: 'No medicine in the dispensary store yet. The stock is kept in the stores records.', children: []),
          builder: (context, rows, sel) => Group(
            title: '',
            top: 12,
            children: [
              for (final m in rows)
                Builder(builder: (context) {
                  final rank = m['rank'] as int, soon = m['soon'] as int?;
                  final gone = soon != null && soon <= now;
                  return Item(
                    icon: Icons.healing_outlined,
                    tint: rank == 0 || rank == 1 ? Tint.red : rank == 2 ? Tint.amber : Tint.teal,
                    title: '${m['name']}',
                    tag: switch (rank) { 0 => 'Out', 1 => 'Low', 2 => gone ? 'Expired' : 'Expiring', _ => null },
                    tagTint: rank == 2 ? Tint.amber : Tint.red,
                    meta: [if (((m['low'] as int?) ?? 0) > 0) 'low at ${m['low']}', if (soon != null) '${gone ? 'expired' : 'expires'} ${shortDate(soon)}'].join(' · '),
                    right: '${m['left']} ${m['unit']}',
                    rightTint: rank <= 1 ? Tint.red : Tint.muted,
                    onTap: canAsk ? () => openRestock(context, name: '${m['name']}', item: m['id'] as List<int>) : null,
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _requestsTab(SchoolCtx s, List<Map<String, Object?>> asks) => ManagedList<Map<String, Object?>>(
    id: 'medicine-requests',
    what: 'requests',
    specs: [
      FilterSpec('step', 'Step', [for (final st in {for (final r in asks) (r['pstatus'] as int?) ?? -1}.toList()..sort()) ('$st', st < 0 ? 'Asked' : purchaseStep(st))]),
    ],
    rowsFor: (f) => [for (final r in asks) if (f['step'] == null || '${(r['pstatus'] as int?) ?? -1}' == f['step']) r],
    keyOf: (r) => '${r['name']}|${r['created']}|${r['who']}',
    empty: const Group(title: '', top: 12, empty: 'No restock requests.', children: []),
    builder: (context, rows, sel) => Group(
      title: '',
      top: 12,
      children: [
        for (final r in rows)
          Builder(builder: (context) {
            final st = r['pstatus'] as int?;
            return Item(
              icon: Icons.archive_outlined,
              tint: st == 3 ? Tint.red : st != null && st >= 4 ? Tint.teal : Tint.amber,
              title: '${r['name']} × ${r['qty']}',
              meta: [if (r['who'] != null) r['who'], shortDate(r['created'] as int?), if (r['why'] != null) r['why']].join(' · '),
              tag: st == null ? 'Asked' : purchaseStep(st),
              tagTint: st == 3 ? Tint.red : st != null && st >= 4 ? Tint.teal : Tint.amber,
            );
          }),
      ],
    ),
  );

  Widget _reportsTab(SchoolCtx s, List<Map<String, Object?>> visits, List<Map<String, Object?>> allDoses, List<Map<String, Object?>> terms) {
    final termList = [for (final t in terms) ('${t['name']}', (t['starts'] as int?) ?? 0, (t['ends'] as int?) ?? 0)];
    final visitRows = byPeriod([for (final x in visits) ((x['time'] as int?) ?? 0, 0)], period, termList);
    final doseRows = byPeriod([for (final d in allDoses) ((d['given'] as int?) ?? 0, (d['cost'] as int?) ?? 0)], period, termList);
    final reasons = visitsByReason([for (final x in visits) '${x['complaint']}']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Segments<Period>(items: const [(Period.week, 'Week'), (Period.month, 'Month'), (Period.term, 'Term'), (Period.year, 'Year')], value: period, onChanged: (p) => setState(() => period = p)),
        ),
        Group(
          title: 'Visits',
          empty: 'No visits.',
          children: [for (final e in visitRows.entries) Item(icon: Icons.medical_services_outlined, tint: Tint.muted, title: e.key, right: plural(e.value.$1, 'visit'))],
        ),
        Group(
          title: 'Medicine used',
          empty: 'No medicine used.',
          children: [for (final e in doseRows.entries) Item(icon: Icons.healing_outlined, tint: Tint.muted, title: e.key, meta: plural(e.value.$1, 'dose'), right: s.cash(e.value.$2))],
        ),
        Group(
          title: 'Visits by reason',
          empty: 'No visits.',
          children: [for (final r in reasons.take(12)) Item(icon: Icons.local_hospital_outlined, tint: Tint.muted, title: r.$1, right: '${r.$2}')],
        ),
      ],
    );
  }
}
