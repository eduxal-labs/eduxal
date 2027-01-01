// One promotion, as a person sees it before and after it runs: who goes up, who stays and who waits for a decision, class by class with the reason for each, and the classes
// that will be made. Anyone can be changed by hand until it runs. Confirming sends it to the school, which moves the students a batch at a time; it can be undone as a whole while
// nothing has been built on it.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../../data/ids.dart';
import '../../proto/actions.pb.dart';
import '../../ui/kit.dart';
import '../../ui/scope.dart';
import 'fields.dart';
import 'promotion_data.dart';
import 'years_data.dart';

class PromotionRunPage extends StatefulWidget {
  const PromotionRunPage({super.key, required this.run});
  final String run;
  @override
  State<PromotionRunPage> createState() => _PromotionRunPageState();
}

class _PromotionRunPageState extends State<PromotionRunPage> {
  String? _open;
  bool _chosen = false;

  @override
  Widget build(BuildContext context) => SchoolWatch<({Run? run, Map<int, int> counts, List<RunClass> classes, List<String> make, int moved})>(
    tables: const {'promotions', 'promotion_items', 'years', 'terms', 'streams', 'grades'},
    query: (db, _) {
      final run = readRuns(db, readYears(db)).where((r) => r.id == widget.run).firstOrNull;
      return (
        run: run,
        counts: run == null ? const {} : runCounts(db, widget.run),
        classes: run == null ? const [] : readRunClasses(db, widget.run),
        make: run == null ? const [] : classesToMake(db, widget.run),
        moved: db.count('SELECT count(*) FROM promotion_items WHERE run = ? AND done = 1 AND kind IN (0, 1, 3)', [bytesOf(widget.run)]),
      );
    },
    builder: (context, d) {
      final s = School.of(context);
      final run = d.run;
      if (run == null) return const DrillPage(title: 'Promotion', children: [Hint('This promotion is not on this device.')]);
      final up = d.counts[kPromote] ?? 0, stay = d.counts[kRetain] ?? 0, wait = d.counts[kUndecided] ?? 0, leave = d.counts[kFinish] ?? 0;
      final total = up + stay + wait + leave;
      final may = s.access.anywhere('placements', 'confirm');
      // the classes with students to decide come first, and the first of them is open
      final classes = [...d.classes]..sort((a, b) => (b.wait > 0 ? 1 : 0) - (a.wait > 0 ? 1 : 0));
      final open = _chosen ? _open : classes.where((c) => c.wait > 0).firstOrNull?.id ?? classes.firstOrNull?.id;
      final editable = run.state == sPrepared || run.state == sRunning || run.state == sDone;
      return DrillPage(
        title: 'Promotion of ${run.name}',
        named: true,
        subtitle: switch (run.state) { sPrepared => 'Waiting for you to confirm', sRunning => 'Moving students', sDone => 'Done', sUndone => 'Undone', _ => 'Set aside' },
        action: run.state == sPrepared && may ? 'Confirm and move $up ${up == 1 ? 'student' : 'students'}' : null,
        onAction: run.state == sPrepared && may && total > 0 ? () => _confirm(context, run, up, stay, wait, leave, d.make) : null,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Summary(run: run, up: up, stay: stay, wait: wait, leave: leave, moved: d.moved, total: total, may: may, make: d.make),
                  const SizedBox(height: 16),
                  if (classes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(run.state == sUndone || run.state == sAside ? 'Prepare it again to see who would go where.' : 'No student takes part: none is in a class of that period.', style: Ex.text(size: 14, color: kMuted)),
                    ),
                  for (final c in classes) ...[
                    _ClassCard(run: run, cls: c, open: open == c.id, editable: editable && may, onToggle: () => setState(() {
                      _chosen = true;
                      _open = open == c.id ? null : c.id;
                    })),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  Future<void> _confirm(BuildContext context, Run run, int up, int stay, int wait, int leave, List<String> make) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Move the students of ${run.name}?',
      body: '${[
        if (up > 0) '${plural(up, 'student')} go up',
        if (stay > 0) '${plural(stay, 'student')} stay in their grade',
        if (leave > 0) '${plural(leave, 'student')} leave',
      ].join(', ')}.${wait > 0 ? ' ${plural(wait, 'student')} with too few marks are not moved: you decide for them.' : ''}${make.isNotEmpty ? ' ${plural(make.length, 'class', 'classes')} will be made.' : ''} You can undo it while nothing has been built on it.',
      yes: 'Move them',
    );
    if (!ok) return;
    s.sync.act(
      'placements',
      'confirm',
      PlacementsConfirm(run: bytesOf(run.id)),
      what: 'Confirm the promotion of ${run.name}',
      local: (l) => l.put('promotions', {'id': bytesOf(run.id), 'state': sRunning, 'ran': DateTime.now().millisecondsSinceEpoch, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('The school is moving the students.', offline: !s.sync.online);
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.run, required this.up, required this.stay, required this.wait, required this.leave, required this.moved, required this.total, required this.may, required this.make});
  final Run run;
  final int up;
  final int stay;
  final int wait;
  final int leave;
  final int moved;
  final int total;
  final bool may;
  final List<String> make;

  Widget _n(int n, String label, Tint t) => Padding(
    padding: const EdgeInsets.only(right: 22, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$n', style: Ex.heading(size: 22, color: t == Tint.ink ? Ex.ink : t.fg)),
        Text(label, style: Ex.text(size: 12.5, color: kMuted)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final words = switch (run.state) {
      sPrepared => 'Nothing has moved yet. Look at who goes where, change anyone by hand, then confirm.',
      sRunning => 'The school is moving the students: $moved of ${up + stay + leave} so far.',
      sDone => 'Done ${date(run.ran)}. ${wait > 0 ? '$wait ${wait == 1 ? 'student was' : 'students were'} not moved: decide for them below.' : 'Everyone was moved.'}',
      sUndone => 'Undone ${date(run.undone)}. Everyone is back where they were.',
      _ => 'Set aside. Nothing was moved.',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kCardBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(children: [_n(up, 'go up', Tint.teal), _n(stay, 'stay in their grade', Tint.ink), _n(wait, 'to decide', wait > 0 ? Tint.amber : Tint.muted), if (leave > 0) _n(leave, 'leave', Tint.ink)]),
          const SizedBox(height: 4),
          Text(words, style: Ex.text(size: 14, color: kBody, height: 1.4)),
          if (run.state == sRunning) ...[const SizedBox(height: 10), ExBar(value: (up + stay + leave) == 0 ? 0 : moved / (up + stay + leave))],
          if (make.isNotEmpty && (run.state == sPrepared || run.state == sRunning)) ...[
            const SizedBox(height: 10),
            Text('Classes that will be made: ${make.join(', ')}.', style: Ex.text(size: 13, color: kMuted, height: 1.4)),
          ],
          if (may) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (run.state == sPrepared || run.state == sUndone || run.state == sAside)
                  TextButton.icon(onPressed: () => _again(context), icon: const Icon(LucideIcons.refreshCw, size: 16), label: const Text('Prepare again from the marks now')),
                if (run.state == sPrepared) TextButton.icon(onPressed: () => _aside(context), icon: const Icon(LucideIcons.archive, size: 16), label: const Text('Set aside')),
                if (run.state == sDone || run.state == sRunning) TextButton.icon(style: TextButton.styleFrom(foregroundColor: Ex.redInk), onPressed: () => _undo(context), icon: const Icon(LucideIcons.rotateCcw, size: 16), label: const Text('Undo it all')),
              ],
            ),
          ],
          if (!s.sync.online && run.state != sDone) const Hint('You are offline: what you change is saved on this device and sent when you are online.'),
        ],
      ),
    );
  }

  void _again(BuildContext context) {
    final s = School.of(context);
    s.sync.act('placements', 'prepare', PlacementsPrepare(kind: Int64(run.kind), period: bytesOf(run.period)), what: 'Prepare the promotion of ${run.name} again');
    done('Preparing it again from the marks now. What you decided by hand stays.', offline: !s.sync.online);
  }

  Future<void> _aside(BuildContext context) async {
    final s = School.of(context);
    final ok = await confirm(context, title: 'Set this promotion aside?', body: 'Nothing is moved. You can prepare it again later.', yes: 'Set aside');
    if (!ok) return;
    s.sync.act(
      'placements',
      'aside',
      PlacementsAside(run: bytesOf(run.id)),
      what: 'Set aside the promotion of ${run.name}',
      local: (l) => l.put('promotions', {'id': bytesOf(run.id), 'state': sAside, 'updated': DateTime.now().millisecondsSinceEpoch}),
    );
    done('Set aside.', offline: !s.sync.online);
  }

  Future<void> _undo(BuildContext context) async {
    final s = School.of(context);
    final ok = await confirm(
      context,
      title: 'Undo the promotion of ${run.name}?',
      body: 'Every student goes back to the class they were in, and the classes it made are taken away. It cannot be undone once teachers or registers have been set up in the new classes, and the school will say so.',
      yes: 'Undo it',
      danger: true,
    );
    if (!ok) return;
    s.sync.act('placements', 'undo', PlacementsUndo(run: bytesOf(run.id)), what: 'Undo the promotion of ${run.name}');
    done('Asked the school to undo it.', offline: !s.sync.online);
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.run, required this.cls, required this.open, required this.editable, required this.onToggle});
  final Run run;
  final RunClass cls;
  final bool open;
  final bool editable;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final bits = [
      if (cls.up > 0) '${cls.up} up',
      if (cls.stay > 0) '${cls.stay} stay',
      if (cls.finish > 0) '${cls.finish} leave',
      if (cls.wait > 0) '${cls.wait} to decide',
    ].join(' · ');
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Ex.white, border: Border.all(color: cls.wait > 0 ? const Color(0xFFE8B84A) : kCardBorder), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: open,
            child: Item(
              icon: Icons.groups_outlined,
              tint: cls.wait > 0 ? Tint.amber : Tint.ink,
              title: cls.name,
              meta: bits,
              onTap: onToggle,
              trailing: SizedBox(width: 36, child: AnimatedRotation(turns: open ? 0.5 : 0, duration: const Duration(milliseconds: 180), child: const Icon(LucideIcons.chevronDown, size: 18, color: Ex.muted))),
            ),
          ),
          if (open)
            SchoolWatch<List<RunItem>>(
              tables: const {'promotion_items', 'students', 'grades'},
              query: (db, _) => readRunItems(db, run.id, cls.id),
              builder: (context, items) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final i in items) ...[
                    const Divider(height: 1, thickness: 1, color: kLine),
                    _StudentRow(run: run, item: i, editable: editable && (!i.done), where: destination(s.db, i)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.run, required this.item, required this.editable, required this.where});
  final Run run;
  final RunItem item;
  final bool editable;
  final String where;

  @override
  Widget build(BuildContext context) {
    final (tint, words) = switch (item.kind) {
      kPromote => (Tint.teal, 'Goes to $where'),
      kRetain => (Tint.ink, 'Stays in $where'),
      kFinish => (Tint.ink, 'Leaves the school'),
      _ => (Tint.amber, 'Waiting for you'),
    };
    return Item(
      icon: Icons.person_outline,
      title: item.name,
      tag: item.kind == kUndecided ? 'Decide' : (item.hand ? 'By hand' : null),
      tagTint: item.kind == kUndecided ? Tint.amber : Tint.muted,
      meta: '$words · ${item.reason}${item.done ? ' · done' : ''}',
      tint: tint,
      chevron: editable,
      onTap: editable ? () => _decide(context) : null,
    );
  }

  Future<void> _decide(BuildContext context) async {
    final s = School.of(context);
    final grade = s.db.first('SELECT g.id, g.name, g.position, g.curriculum FROM streams st JOIN grades g ON g.id = st.grade WHERE st.id = ?', [bytesOf(item.was)]);
    final next = grade == null ? null : s.db.first('SELECT id, name FROM grades WHERE curriculum = ? AND position > ? ORDER BY position LIMIT 1', [grade['curriculum'], grade['position']]);
    final cls = (s.db.value('SELECT name FROM streams WHERE id = ?', [bytesOf(item.was)]) as String?) ?? '';
    final pick = await pickOne<(int, String?)>(
      context,
      title: item.name,
      options: [
        (
          (kPromote, null),
          next == null ? 'Finishes: leaves the school' : 'Goes up to ${next['name']} $cls',
          item.reason,
        ),
        ((kRetain, null), 'Stays in ${grade?['name'] ?? 'the grade'}', null),
        if (next != null) ((kPromote, 'other'), 'Goes up to another class of ${next['name']}…', null),
      ],
    );
    if (pick == null || !context.mounted) return;
    String? name;
    if (pick.$2 == 'other') {
      await openForm(
        context,
        title: 'The class in ${next!['name']}',
        submit: 'Use it',
        fields: [FieldSpec('name', 'Class', required: true, value: cls, max: 60)],
        onSubmit: (v) async => name = v.text('name'),
      );
      if (name == null) return;
    }
    s.sync.act(
      'placements',
      'decide',
      PlacementsDecide(run: bytesOf(run.id), student: bytesOf(item.student), kind: Int64(pick.$1), name: name),
      what: 'Decide for ${item.name}',
      local: (l) => l.put('promotion_items', {
        'run': bytesOf(run.id),
        'student': bytesOf(item.student),
        'kind': next == null && pick.$1 == kPromote ? kFinish : pick.$1,
        'why': 5,
        'hand': 1,
        if (pick.$1 == kPromote && next != null) 'grade': next['id'],
        if (pick.$1 == kRetain && grade != null) 'grade': grade['id'],
        'name': ?name,
      }),
    );
    done('${item.name} decided.', offline: !s.sync.online);
  }
}
