// Step 5 of an automatic exam: the days and the sessions of a day. The days are real dates from a calendar (an exam lasts weeks): every school day between
// the first and the last day is on, weekends and holidays are off, and any date can be switched on or off. The sessions (start, end, with the breaks
// between them) are the same for all days or different for a date. It says whether the time is enough for all the papers.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../screens/office_b_common.dart' show sheet;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'plan.dart';
import 'plan_check.dart';
import 'solver.dart' show dateWords, clock;
import 'steps_ctl.dart';

const _dayMs = 86400000;
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Months of dates, a tap on a day. Days switched on are dark, days that are off are light, dates outside [from] to [to] are not shown.
class DayPicker extends StatelessWidget {
  const DayPicker({
    super.key,
    required this.from,
    required this.to,
    required this.on,
    required this.onTap,
    this.mark,
  });
  final int from;
  final int to;
  final bool Function(int date) on;
  final void Function(int date) onTap;

  /// A small dot under a date (a date with its own sessions).
  final bool Function(int date)? mark;

  @override
  Widget build(BuildContext context) {
    final a = DateTime.fromMillisecondsSinceEpoch(from, isUtc: true),
        b = DateTime.fromMillisecondsSinceEpoch(to, isUtc: true);
    final months = <DateTime>[];
    for (
      var m = DateTime.utc(a.year, a.month);
      !m.isAfter(b);
      m = DateTime.utc(m.year, m.month + 1)
    ) {
      months.add(m);
    }
    return LayoutBuilder(
      builder: (context, box) {
        final cell = 44.0 > box.maxWidth / 7 ? 44.0 : box.maxWidth / 7;
        return IntrinsicHeight(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minWidth: cell * 7,
            maxWidth: cell * 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in months) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 6, left: 6),
                    child: Text(
                      '${_months[m.month - 1]} ${m.year}',
                      style: Ex.heading(size: 15),
                    ),
                  ),
                  Row(
                    children: [
                      for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                        SizedBox(
                          width: cell,
                          child: Center(
                            child: Text(
                              d,
                              style: Ex.text(size: 12, color: kMuted),
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (var week = 0; week < 6; week++)
                    () {
                      final first = DateTime.utc(
                        m.year,
                        m.month,
                        1 +
                            week * 7 -
                            (DateTime.utc(m.year, m.month, 1).weekday - 1),
                      );
                      final cells = <Widget>[];
                      var any = false;
                      for (var i = 0; i < 7; i++) {
                        final d = first.add(Duration(days: i));
                        final ms = d.millisecondsSinceEpoch;
                        final inMonth = d.month == m.month,
                            inRange = ms >= from - (from % _dayMs) && ms <= to;
                        if (inMonth && inRange) any = true;
                        cells.add(
                          inMonth && inRange
                              ? _DayCell(
                                  size: cell,
                                  date: ms,
                                  on: on(ms),
                                  mark: mark?.call(ms) ?? false,
                                  onTap: () => onTap(ms),
                                )
                              : SizedBox(width: cell, height: 44),
                        );
                      }
                      return any
                          ? Row(children: cells)
                          : const SizedBox.shrink();
                    }(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.size,
    required this.date,
    required this.on,
    required this.mark,
    required this.onTap,
  });
  final double size;
  final int date;
  final bool on;
  final bool mark;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final d = DateTime.fromMillisecondsSinceEpoch(date, isUtc: true);
    return Semantics(
      button: true,
      selected: on,
      label: '${dateWords(date)}, ${on ? 'on' : 'off'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: size,
          height: 44,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              decoration: BoxDecoration(
                color: on ? Ex.ink : Ex.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: on ? Ex.ink : Ex.line2),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '${d.day}',
                    style: Ex.text(
                      size: 14,
                      weight: on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? Ex.white : Ex.faint,
                    ),
                  ),
                  if (mark)
                    Positioned(
                      bottom: 2,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: on ? Ex.white : Ex.muted,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DaysStep extends StatelessWidget {
  const DaysStep(this.c, {super.key});
  final StepsCtl c;

  void _toggle(int date) {
    final p = c.plan;
    final wd = DateTime.fromMillisecondsSinceEpoch(date, isUtc: true).weekday;
    final normally = teachesOn(wd, readDays(c.s.db));
    final nowOn = examDates(p, date, date).isNotEmpty;
    if (nowOn) {
      p.daysOn.remove(date);
      if (normally) p.daysOff.add(date);
    } else {
      p.daysOff.remove(date);
      if (!normally) p.daysOn.add(date);
    }
    c.changed();
  }

  @override
  Widget build(BuildContext context) {
    final p = c.plan;
    readDays(c.s.db);
    final dates = examDates(p, c.starts, c.ends);
    final room = roomFor(p, c.starts, c.ends);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Note(
          '${plural(dates.length, 'day')} chosen between ${dateWords(c.starts)} and ${dateWords(c.ends)}. School days are on; weekends and holidays are off. Tap a date to switch it.',
          tint: Tint.muted,
        ),
        Group(
          title: 'Days',
          top: 18,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: DayPicker(
                from: c.starts,
                to: c.ends,
                on: (d) => examDates(p, d, d).isNotEmpty,
                onTap: _toggle,
                mark: (d) => p.slotsOf.containsKey(d),
              ),
            ),
          ],
        ),
        Group(
          title: 'Sessions of a day',
          top: 22,
          trailing: Tip(
            icon: Icons.add,
            label: 'Add',
            onPressed: () => _add(context, p.slots, null),
          ),
          empty: 'No session yet.',
          children: [
            for (final (i, s) in p.slots.indexed)
              Item(
                icon: Icons.schedule,
                title: '${clock(s.start)} to ${clock(s.end)}',
                meta: [
                  '${s.length} minutes',
                  if (i > 0)
                    'break of ${s.start - p.slots[i - 1].end} minutes before',
                ].join(' · '),
                trailing: Tip(
                  icon: Icons.delete_outline,
                  label: 'Remove',
                  danger: true,
                  onPressed: p.slots.length < 2
                      ? null
                      : () => _remove(p.slots, i, null),
                ),
                onTap: () => _edit(context, p.slots, i, null),
              ),
          ],
        ),
        Group(
          title: 'A date that is different',
          top: 22,
          trailing: dates.isEmpty
              ? null
              : Tip(
                  icon: Icons.add,
                  label: 'Add',
                  onPressed: () => _differentDate(context, dates),
                ),
          empty:
              'Every day has the same sessions. A short day, a day with one session, can be set here.',
          children: [
            for (final d in p.slotsOf.keys.toList()..sort())
              Item(
                icon: Icons.event_note_outlined,
                title: dateWords(d),
                meta: p.slotsOf[d]!
                    .map((s) => '${clock(s.start)}–${clock(s.end)}')
                    .join('  '),
                trailing: Tip(
                  icon: Icons.close,
                  label: 'Same as the others',
                  danger: true,
                  onPressed: () {
                    p.slotsOf.remove(d);
                    c.changed();
                  },
                ),
                onTap: () => _editDate(context, d),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _fit(room),
      ],
    );
  }

  Widget _fit(Room r) {
    final words = r.sessions == 0
        ? 'There are no sessions yet.'
        : r.enough
        ? 'The time is enough: ${plural(r.papers, 'paper')} for ${plural(r.sessions, 'session')} on ${plural(r.days, 'day')}.'
        : [
            if (r.longestSession < r.longestPaper)
              'The longest paper takes ${r.longestPaper} minutes and the longest session is ${r.longestSession}.',
            if (r.sessions < r.needSessions)
              'One grade has ${r.needSessions} papers and there are ${r.sessions} sessions.',
            if (r.days < r.needDays)
              'At ${plural2(c.plan.rules.maxPerDay, 'paper')} a day, ${r.needDays} days are needed.',
          ].join(' ');
    return Note(
      words,
      tint: r.enough ? Tint.teal : Tint.amber,
      icon: r.enough ? Icons.check_circle_outline : Icons.warning_amber_rounded,
    );
  }

  void _remove(List<Slot> list, int i, int? date) {
    list.removeAt(i);
    c.changed();
  }

  Future<void> _add(BuildContext context, List<Slot> list, int? date) async {
    final last = list.isEmpty ? null : list.last;
    final start = last == null ? 480 : (last.end + 30).clamp(0, 1380);
    final s = Slot(start, (start + 120).clamp(0, 1440));
    list.add(s);
    list.sort((a, b) => a.start.compareTo(b.start));
    c.changed();
    await _edit(context, list, list.indexOf(s), date);
  }

  Future<void> _edit(
    BuildContext context,
    List<Slot> list,
    int i,
    int? date,
  ) async {
    final cur = list[i];
    final out = await sheet<Slot>(
      context,
      title: 'A session',
      builder: (x) => _SlotEditor(
        slot: cur,
        before: i > 0 ? list[i - 1] : null,
        after: i + 1 < list.length ? list[i + 1] : null,
      ),
    );
    if (out == null) return;
    list[i] = out;
    list.sort((a, b) => a.start.compareTo(b.start));
    c.changed();
  }

  Future<void> _differentDate(BuildContext context, List<int> dates) async {
    final pick = await pickOne<int>(
      context,
      title: 'Which date?',
      options: [
        for (final d in dates)
          if (!c.plan.slotsOf.containsKey(d)) (d, dateWords(d), null),
      ],
    );
    if (pick == null) return;
    c.plan.slotsOf[pick] = [...c.plan.slots];
    c.changed();
    if (context.mounted) await _editDate(context, pick);
  }

  Future<void> _editDate(BuildContext context, int date) async {
    await go(context, _DatePage(c: c, date: date));
  }
}

class _DatePage extends StatelessWidget {
  const _DatePage({required this.c, required this.date});
  final StepsCtl c;
  final int date;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final list = c.plan.slotsOf[date];
      if (list == null)
        return const DrillPage(
          title: 'A date',
          children: [
            Note(
              'This date has the same sessions as the others.',
              tint: Tint.muted,
            ),
          ],
        );
      final step = DaysStep(c);
      return DrillPage(
        title: dateWords(date), named: true,
        subtitle: 'Its own sessions',
        children: [
          Group(
            title: 'Sessions',
            top: 8,
            trailing: Tip(
              icon: Icons.add,
              label: 'Add',
              onPressed: () => step._add(context, list, date),
            ),
            children: [
              for (final (i, s) in list.indexed)
                Item(
                  icon: Icons.schedule,
                  title: '${clock(s.start)} to ${clock(s.end)}',
                  meta: '${s.length} minutes',
                  trailing: Tip(
                    icon: Icons.delete_outline,
                    label: 'Remove',
                    danger: true,
                    onPressed: list.length < 2
                        ? null
                        : () => step._remove(list, i, date),
                  ),
                  onTap: () => step._edit(context, list, i, date),
                ),
            ],
          ),
        ],
      );
    },
  );
}

class _SlotEditor extends StatefulWidget {
  const _SlotEditor({required this.slot, this.before, this.after});
  final Slot slot;
  final Slot? before;
  final Slot? after;
  @override
  State<_SlotEditor> createState() => _SlotEditorState();
}

class _SlotEditorState extends State<_SlotEditor> {
  late int _a = widget.slot.start, _b = widget.slot.end;

  String? get _error {
    if (_b <= _a) return 'A session must end after it starts.';
    if (widget.before != null && _a < widget.before!.end)
      return 'It starts before the session before it ends.';
    if (widget.after != null && _b > widget.after!.start)
      return 'It ends after the next session starts.';
    return null;
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LayoutBuilder(
        builder: (c, box) {
          final start = ExTimeField(
            label: 'Starts',
            value: TimeOfDay(hour: _a ~/ 60, minute: _a % 60),
            onChanged: (t) => setState(() => _a = t.hour * 60 + t.minute),
          );
          final end = ExTimeField(
            label: 'Ends',
            value: TimeOfDay(hour: _b ~/ 60, minute: _b % 60),
            onChanged: (t) => setState(() => _b = t.hour * 60 + t.minute),
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: start),
              const SizedBox(width: 12),
              Expanded(child: end),
            ],
          );
        },
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Note(
            _error!,
            tint: Tint.amber,
            icon: Icons.warning_amber_rounded,
          ),
        ),
      const SizedBox(height: 16),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _error != null
            ? null
            : () => Navigator.of(context).pop(Slot(_a, _b)),
        child: const Text('Done'),
      ),
    ],
  );
}
