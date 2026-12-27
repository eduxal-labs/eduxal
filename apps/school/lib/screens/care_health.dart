// Stage 4b, Health: a full sick-bay visit, medicine given from the dispensary's stock (with an allergy
// warning), restocking, and the dispensary reports. Details are for dispensary staff and the student's own
// family; everyone else is shown only that a student is resting or away (the school sends them nothing more).

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/db.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'care_logic.dart';
import 'office_a_common.dart' show PlusButton;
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
              Field(label: 'Complaint', child: TextField(controller: complaint, decoration: box(hint: 'For example: headache'), onChanged: (_) => setState(() {}))),
              Field(label: 'Temperature', hint: 'Degrees, for example 38.5', child: TextField(controller: temp, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: '36.8'), onChanged: (_) => setState(() {}))),
              if (!tempOk) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Between 30 and 45 degrees.')),
              Field(label: 'Seen', child: TextField(controller: obs, minLines: 2, maxLines: 4, decoration: box(hint: 'Pulse, rash, anything you saw'))),
              Field(label: 'Done', child: TextField(controller: done_, minLines: 2, maxLines: 4, decoration: box(hint: 'What was done'))),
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
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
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
        Field(label: 'How many', child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: box(hint: '1'), onChanged: (_) => setState(() {}))),
        Field(label: 'Dose', child: TextField(controller: dose, decoration: box(hint: 'For example: 1 tablet'))),
        if (a != null) Field(label: 'Reason', child: TextField(controller: why, decoration: box(hint: 'Why it is safe'), onChanged: (_) => setState(() {}))),
        SheetButtons(primary: 'Give', onPrimary: ok ? () => widget.onGive(pick!, n!, dose.text.trim(), why.text.trim()) : () {}),
      ],
    );
  }
}

Future<void> openRestock(BuildContext context) {
  final s = School.of(context);
  return sheet<void>(
    context,
    title: 'Ask to restock',
    builder: (c) => _RestockSheet(
      known: medicineChoices(s.db),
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
  const _RestockSheet({required this.onAsk, required this.known});
  final List<Medicine> known;
  final void Function(String name, List<int>? item, int qty, int price, String why) onAsk;
  @override
  State<_RestockSheet> createState() => _RestockSheetState();
}

class _RestockSheetState extends State<_RestockSheet> {
  final name = TextEditingController(), qty = TextEditingController(), price = TextEditingController(), why = TextEditingController();
  List<int>? item;
  @override
  void dispose() {
    for (final c in [name, qty, price, why]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get ok => name.text.trim().isNotEmpty && (int.tryParse(qty.text.trim()) ?? 0) > 0 && parseCents(price.text) != null;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.known.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [for (final m in widget.known) Toggle(m.name, on: item != null && sameId(item, m.id), onTap: () => setState(() { item = m.id; name.text = m.name; }))]),
      Field(label: 'Medicine', child: TextField(controller: name, decoration: box(hint: 'For example: paracetamol'), onChanged: (_) => setState(() => item = null))),
      Field(label: 'How many', child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: box(hint: '50'), onChanged: (_) => setState(() {}))),
      Field(label: 'Price each', child: TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: box(hint: '5.00'), onChanged: (_) => setState(() {}))),
      Field(label: 'Why', child: TextField(controller: why, decoration: box(hint: 'Optional'))),
      SheetButtons(primary: 'Ask', onPrimary: ok ? () => widget.onAsk(name.text.trim(), item, int.parse(qty.text.trim()), parseCents(price.text)!, why.text.trim()) : () {}),
    ],
  );
}

/// Medicine in the dispensary store: what is left and good, the low mark and the soonest expiry.
List<Map<String, Object?>> _stock(Db db) {
  if (!db.hasTable('stock')) return const [];
  final now = DateTime.now().millisecondsSinceEpoch;
  final left = {for (final m in medicineChoices(db)) hexOf(m.id): m.left};
  return [
    for (final r in db.select('SELECT s.id, s.name, s.unit, s.low, (SELECT min(b.expiry) FROM batches b WHERE b.item = s.id AND b.qty > 0 AND b.expiry > ?) AS soon FROM stock s JOIN stores t ON t.id = s.store WHERE t.kind = 4 AND s.archived = 0 ORDER BY s.name', [now]))
      {...r, 'left': left[hexOf(r['id'])] ?? 0},
  ];
}

/// The dispensary: medicine given, stock, restock asks and the reports.
class DispensaryPage extends StatefulWidget {
  const DispensaryPage({super.key});
  @override
  State<DispensaryPage> createState() => _DispensaryPageState();
}

class _DispensaryPageState extends State<DispensaryPage> {
  Period period = Period.month;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    return SchoolWatch<(List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>, List<Map<String, Object?>>)>(
      tables: const {'doses', 'visits', 'restocks', 'students', 'terms', 'stock', 'batches', 'stores'},
      query: (db, s) => (
        db.select('SELECT d.*, st.name AS sname FROM doses d JOIN students st ON st.id = d.student ORDER BY d.given DESC LIMIT 40'),
        db.select('SELECT * FROM restocks ORDER BY created DESC LIMIT 20'),
        db.select('SELECT id, complaint, time, outcome FROM visits WHERE complaint IS NOT NULL'),
        db.select('SELECT given, cost, qty, name FROM doses'),
        db.select('SELECT name, starts, ends FROM terms'),
        _stock(db),
      ),
      builder: (context, v) {
        final (given, asks, visits, allDoses, terms, stock) = v;
        final termList = [for (final t in terms) ('${t['name']}', (t['starts'] as int?) ?? 0, (t['ends'] as int?) ?? 0)];
        final visitRows = byPeriod([for (final x in visits) ((x['time'] as int?) ?? 0, 0)], period, termList);
        final doseRows = byPeriod([for (final d in allDoses) ((d['given'] as int?) ?? 0, (d['cost'] as int?) ?? 0)], period, termList);
        final reasons = visitsByReason([for (final x in visits) '${x['complaint']}']);
        return AreaPage(
          title: 'Dispensary',
          action: s.access.anywhere('restocks', 'ask') ? 'Restock' : null,
          onAction: () => openRestock(context),
          children: [
            const SizedBox(height: 10),
            Group(
              title: 'Medicine given',
              empty: 'Nothing given yet. Open a visit and give medicine.',
              children: [
                for (final d in given)
                  Item(
                    icon: Icons.healing_outlined,
                    tint: d['override'] != null ? Tint.red : Tint.teal,
                    title: '${d['name']} × ${d['qty']}',
                    meta: [d['sname'], if (d['dose'] != null) d['dose'], if (d['override'] != null) 'allergy reason: ${d['override']}'].join(' · '),
                    right: s.cash((d['cost'] as int?) ?? 0),
                  ),
              ],
            ),
            Group(
              title: 'Stock',
              empty: 'No medicine in the dispensary store yet. The stock is kept in the stores records.',
              children: [
                for (final m in stock)
                  Item(
                    icon: Icons.healing_outlined,
                    tint: ((m['left'] as int?) ?? 0) <= ((m['low'] as int?) ?? 0) ? Tint.red : (m['soon'] != null && (m['soon'] as int) < DateTime.now().millisecondsSinceEpoch + 30 * 86400000) ? Tint.amber : Tint.teal,
                    title: '${m['name']}',
                    meta: [
                      if (((m['left'] as int?) ?? 0) <= ((m['low'] as int?) ?? 0)) 'low',
                      if (m['soon'] != null) 'expires ${shortDate(m['soon'] as int?)}',
                    ].join(' · '),
                    right: '${m['left']} ${m['unit']}',
                  ),
              ],
            ),
            Group(
              title: 'Asked to restock',
              empty: 'No restock asks.',
              trailing: s.access.anywhere('restocks', 'ask') ? PlusButton(tooltip: 'Ask to restock', onPressed: () => openRestock(context)) : null,
              children: [for (final r in asks) Item(icon: Icons.archive_outlined, tint: Tint.muted, title: '${r['name']} × ${r['qty']}', meta: '${r['why'] ?? 'Asked in finance'} · ${shortDate(r['created'] as int?)}')],
            ),
            const SubTitle('Reports'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final p in Period.values) Toggle(const {Period.week: 'Week', Period.month: 'Month', Period.term: 'Term', Period.year: 'Year'}[p]!, on: period == p, onTap: () => setState(() => period = p))],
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
      },
    );
  }
}
