// Step 6 of an automatic exam: rooms and invigilators. Every class sits in its own room at first (a room can be changed); the staff who may invigilate,
// how many times each at most, and the dates a person is away.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/ids.dart';
import '../screens/office_b_common.dart' show sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'exam_data.dart' show XmClass;
import 'plan.dart';
import 'steps_days.dart';
import 'steps_ctl.dart';

class RoomsStep extends StatelessWidget {
  const RoomsStep(this.c, {super.key});
  final StepsCtl c;

  List<String> _pool(SchoolCtx s) => c.plan.invigilators ?? [for (final t in s.db.select('SELECT user FROM teachers')) hexOf(t['user'])];

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    final p = c.plan;
    final staff = staffPool(s.db);
    final pool = _pool(s).toSet();
    final classes = [
      for (final g in p.grades)
        for (final cl in classesOfGrade(s.db, g))
          if (!p.leftOut.contains(cl.id)) cl,
    ];
    final duties = buildInput(s.db, p, starts: c.starts, ends: c.ends).papers.fold<int>(0, (n, x) => n + x.classes.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Note('Each class sits in its own room unless you change it. Each class in each sitting has someone to invigilate.', tint: Tint.muted),
        Group(
          title: 'Rooms',
          top: 18,
          empty: 'No class is in the exam.',
          children: [
            for (final cl in classes)
              Item(icon: LucideIcons.doorOpen, title: cl.name, meta: 'Room: ${p.rooms[cl.id] ?? cl.name}', trailing: const Icon(Icons.edit_outlined, size: 18, color: kMuted), onTap: () => _room(context, cl)),
          ],
        ),
        Group(
          title: 'Who may invigilate',
          top: 22,
          empty: 'The school has no staff yet.',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tip(icon: Icons.select_all, label: 'Teachers', hint: 'All teachers', onPressed: () {
                p.invigilators = null;
                c.changed();
              }),
              const SizedBox(width: 6),
              Tip(icon: Icons.groups_outlined, label: 'All', hint: 'All staff', onPressed: () {
                p.invigilators = [for (final x in staff) x.$1];
                c.changed();
              }),
            ],
          ),
          children: [
            for (final (id, name) in staff)
              Item(
                icon: pool.contains(id) ? Icons.check_box : Icons.check_box_outline_blank,
                tint: pool.contains(id) ? Tint.teal : Tint.muted,
                title: name,
                meta: [
                  if ((p.away[id] ?? const {}).isNotEmpty) 'Away ${plural(p.away[id]!.length, 'day')}',
                  if (s.db.count('SELECT count(*) FROM teachers WHERE user = ?', [bytesOf(id)]) > 0) 'Teacher' else 'Staff',
                ].join(' · '),
                trailing: pool.contains(id) ? Tip(icon: Icons.event_busy_outlined, label: 'Away', hint: 'Dates ${name.split(' ').first} is away', onPressed: () => _away(context, id, name)) : null,
                onTap: () {
                  final next = {...pool};
                  next.contains(id) ? next.remove(id) : next.add(id);
                  p.invigilators = [for (final x in staff) if (next.contains(x.$1)) x.$1];
                  c.changed();
                },
              ),
          ],
        ),
        const SizedBox(height: 18),
        ExSelect<int>(
          label: 'Times each person invigilates, at most',
          choices: [for (final n in [0, 2, 3, 4, 5, 6, 8, 10, 15]) ExChoice(n, n == 0 ? 'No limit' : '$n times')],
          value: p.maxTimes ?? 0,
          searchAbove: 99,
          onChanged: (v) {
            p.maxTimes = (v ?? 0) == 0 ? null : v;
            c.changed();
          },
        ),
        const SizedBox(height: 10),
        Text(
          pool.isEmpty
              ? 'Nobody is chosen: the exam timetable will have no invigilators.'
              : 'About ${plural(duties, 'duty', 'duties')} in all for ${plural(pool.length, 'person', 'people')}: ${(duties / pool.length).ceil()} each at most when shared fairly.',
          style: Ex.text(size: 13, color: kMuted),
        ),
      ],
    );
  }

  Future<void> _room(BuildContext context, XmClass cl) async {
    final p = c.plan;
    final ok = await openForm(
      context,
      title: 'Room of ${cl.name}',
      submit: 'Save',
      fields: [FieldSpec('room', 'Room', required: true, value: p.rooms[cl.id] ?? cl.name, max: 40)],
      onSubmit: (v) async {
        p.rooms[cl.id] = (v.text('room') ?? cl.name).trim();
        c.changed();
      },
    );
    if (ok) toast('Saved.');
  }

  Future<void> _away(BuildContext context, String id, String name) async {
    final p = c.plan;
    await sheet<void>(
      context,
      title: 'Away: $name',
      builder: (x) => _AwayPicker(c: c, id: id),
    );
    if (p.away[id]?.isEmpty ?? false) p.away.remove(id);
    c.changed();
  }
}

class _AwayPicker extends StatefulWidget {
  const _AwayPicker({required this.c, required this.id});
  final StepsCtl c;
  final String id;
  @override
  State<_AwayPicker> createState() => _AwayPickerState();
}

class _AwayPickerState extends State<_AwayPicker> {
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final away = c.plan.away.putIfAbsent(widget.id, () => {});
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tap the dates this person cannot come. They are not asked to invigilate on them.', style: Ex.text(size: 14, color: kMuted)),
        const SizedBox(height: 6),
        DayPicker(from: c.starts, to: c.ends, on: away.contains, onTap: (d) => setState(() => away.contains(d) ? away.remove(d) : away.add(d))),
        const SizedBox(height: 14),
        FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
      ],
    );
  }
}
