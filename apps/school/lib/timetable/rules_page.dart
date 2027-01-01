// The rules of ONE teacher or ONE subject on one page, with a tab for each teaching day. In a day, tap the times that are free, never, or only,
// or the whole day, and say whether the rule must hold or the timetable should try. "Copy to other days" saves making each day by hand. Behind it
// the school keeps ordinary rules: for each way of saying it (never or only, must or try) one rule with the days it covers, and the times that
// differ from one day to the next as that rule's own times on those days. Rules made before this page open in it as they were and are kept. The
// generator and the school's referee both obey each day's own times.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../data/ids.dart';
import '../screens/office_a_common.dart' show hm;
import '../screens/office_b_common.dart' show Toggle;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'limits.dart';

/// What one day says: no rule (free), never at some times, or only at some times; must or try.
class DayRule {
  DayRule({this.mode = -1, this.strong = true, this.whole = true, Set<int>? positions}) : positions = positions ?? {};
  int mode;
  bool strong;
  bool whole;
  Set<int> positions;
  bool get free => mode < 0;
  DayRule copy() => DayRule(mode: mode, strong: strong, whole: whole, positions: {...positions});

  /// The key of the rule that holds this day: mode and strength.
  (int, bool) get key => (mode, strong);
  int? get bits => whole ? null : Limit.periodsOf(positions);
  bool get empty => !free && !whole && positions.isEmpty;

  /// The same times and the same kind of rule?
  bool same(DayRule o) =>
      mode == o.mode &&
      strong == o.strong &&
      (free || (whole == o.whole && (whole || (positions.length == o.positions.length && positions.containsAll(o.positions)))));
}

/// The days of a holder's rules, as the page shows them. A day that more than one rule covers belongs to the first; the later ones stay as they are.
({Map<int, DayRule> days, List<Limit> managed, List<Limit> others}) dayRulesOf(
  List<Limit> all, {
  String? teacher,
  String? subject,
  String? grade,
  String? stream,
}) {
  final mine = [
    for (final l in all)
      if (l.teacher == teacher && l.subject == subject && l.grade == grade && l.stream == stream) l,
  ]..sort((a, b) => a.created.compareTo(b.created));
  final days = <int, DayRule>{};
  final managed = <Limit>[], others = <Limit>[];
  for (final l in mine) {
    final overlap = l.weekdays.any(days.containsKey);
    if (overlap) {
      others.add(l);
      continue;
    }
    managed.add(l);
    for (final d in l.weekdays) {
      final ps = l.positionsOn(d);
      days[d] = DayRule(mode: l.mode, strong: l.strong, whole: ps == null, positions: ps == null ? <int>{} : {...ps});
    }
  }
  return (days: days, managed: managed, others: others);
}

class RulesPage extends StatefulWidget {
  const RulesPage({super.key, this.teacher, this.subject, this.grade, this.stream}) : assert((teacher == null) != (subject == null));
  final String? teacher;
  final String? subject;
  final String? grade;
  final String? stream;
  @override
  State<RulesPage> createState() => _RulesPageState();
}

class _RulesPageState extends State<RulesPage> {
  Map<int, DayRule>? days;
  late List<Limit> managed;
  late List<Limit> others;
  late List<int> weekdays;
  int tab = 0;

  /// The lesson times (position, start, end) a day offers: the bell times of the classes the holder teaches, the short Friday's on its day.
  Map<int, List<({int position, int starts, int ends})>> _times(SchoolCtx s) {
    final streams = <String>{};
    final sql = widget.teacher != null
        ? 'SELECT DISTINCT stream FROM allocations WHERE teacher = ?'
        : 'SELECT DISTINCT stream FROM allocations WHERE subject = ?';
    for (final r in s.db.select(sql, [bytesOf(widget.teacher ?? widget.subject!)])) {
      streams.add(hexOf(r['stream']));
    }
    if (widget.stream != null) {
      streams
        ..clear()
        ..add(widget.stream!);
    }
    final out = <int, List<({int position, int starts, int ends})>>{};
    for (final d in weekdays) {
      final seen = <int, ({int position, int starts, int ends})>{};
      for (final st in streams) {
        final base = s.db.value('SELECT schedule FROM streams WHERE id = ?', [bytesOf(st)]);
        if (base == null) continue;
        Object schedule = base;
        for (final v in s.db.select('SELECT id, days FROM schedules WHERE base = ?', [base])) {
          if (((v['days'] as int?) ?? 0) & (1 << (d - 1)) != 0) schedule = v['id']!;
        }
        for (final p in s.db.select('SELECT position, starts, ends FROM periods WHERE schedule = ? AND kind = 0 ORDER BY position', [schedule])) {
          seen.putIfAbsent(
            (p['position'] as int?) ?? 0,
            () => (position: (p['position'] as int?) ?? 0, starts: (p['starts'] as int?) ?? 0, ends: (p['ends'] as int?) ?? 0),
          );
        }
      }
      if (seen.isEmpty) {
        // nobody's bell times known yet: the first schedule there is
        for (final p in s.db.select(
          'SELECT position, starts, ends FROM periods WHERE kind = 0 AND schedule = (SELECT id FROM schedules WHERE base IS NULL ORDER BY name LIMIT 1) ORDER BY position',
        )) {
          seen[(p['position'] as int?) ?? 0] = (position: (p['position'] as int?) ?? 0, starts: (p['starts'] as int?) ?? 0, ends: (p['ends'] as int?) ?? 0);
        }
      }
      out[d] = seen.values.toList()..sort((a, b) => a.position.compareTo(b.position));
    }
    return out;
  }

  void _load(SchoolCtx s) {
    final store = limitsOf(s);
    final r = dayRulesOf(store.all(), teacher: widget.teacher, subject: widget.subject, grade: widget.grade, stream: widget.stream);
    days = {for (final d in weekdays) d: r.days[d]?.copy() ?? DayRule()};
    managed = r.managed;
    others = r.others;
  }

  @override
  Widget build(BuildContext context) {
    final s = School.of(context);
    weekdays = teachingWeekdays(readDays(s.db));
    if (days == null) _load(s);
    final times = _times(s);
    final who = widget.teacher != null
        ? (s.db.value('SELECT name FROM users WHERE id = ?', [bytesOf(widget.teacher!)]) as String?) ?? 'Teacher'
        : (s.db.value('SELECT name FROM subjects WHERE id = ?', [bytesOf(widget.subject!)]) as String?) ?? 'Subject';
    final day = weekdays[tab.clamp(0, weekdays.length - 1)];
    final cur = days![day]!;
    final slots = times[day] ?? const [];
    // "Only" speaks for the whole week: a day it does not name is not one of the allowed times (the generator and the school both hold to that)
    final only = (days!.values.where((d) => d.mode == 1).toList()..sort((a, b) => a.strong == b.strong ? 0 : (a.strong ? -1 : 1))).firstOrNull;
    void set(void Function() f) => setState(f);
    return DrillPage(
      title: who, named: true,
      subtitle: widget.teacher != null ? 'Times for this teacher' : 'Times for this subject',
      action: 'Save',
      onAction: () => _save(s),
      children: [
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Segments<int>(
            items: [for (var i = 0; i < weekdays.length; i++) (i, dayNames[weekdays[i] - 1].substring(0, 3) + (days![weekdays[i]]!.free ? '' : ' •'))],
            value: tab.clamp(0, weekdays.length - 1),
            expand: false,
            onChanged: (v) => set(() => tab = v),
          ),
        ),
        const SizedBox(height: 16),
        Text(dayNames[day - 1], style: Ex.heading(size: 17)),
        const SizedBox(height: 10),
        Segments<int>(items: const [(-1, 'Free'), (0, 'Never'), (1, 'Only')], value: cur.mode, onChanged: (v) => set(() => cur.mode = v)),
        const SizedBox(height: 8),
        Text(switch (cur.mode) {
          0 => widget.teacher != null ? 'Away: no lesson of theirs at the times you tap.' : 'No lesson of this subject at the times you tap.',
          1 => widget.teacher != null ? 'They teach only at the times you tap.' : 'This subject is taught only at the times you tap.',
          _ => only == null
              ? 'No rule for this day: lessons can go at any time.'
              : 'Another day says Only, so ${only.strong ? 'nothing goes on this day' : 'lessons go on this day only when nothing else fits'}.',
        }, style: Ex.text(size: 13.5, color: kMuted)),
        if (cur.free && only != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton(
                onPressed: () => set(() => days![day] = DayRule(mode: 1, strong: only.strong)),
                child: const Text('Allow the whole day'),
              ),
            ),
          ),
        if (!cur.free) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Toggle('Whole day', on: cur.whole, onTap: () => set(() => cur.whole = !cur.whole)),
              if (!cur.whole)
                for (final p in slots)
                  Toggle(
                    hm(p.starts),
                    on: cur.positions.contains(p.position),
                    onTap: () => set(() => cur.positions.contains(p.position) ? cur.positions.remove(p.position) : cur.positions.add(p.position)),
                  ),
            ],
          ),
          if (!cur.whole && slots.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Note('No bell times are known for this day yet: set the days and bell times first.', tint: Tint.amber),
            ),
          const SizedBox(height: 16),
          Segments<bool>(items: const [(true, 'Must'), (false, 'Try')], value: cur.strong, onChanged: (v) => set(() => cur.strong = v)),
          const SizedBox(height: 8),
          Text(
            cur.strong
                ? 'Must: never broken. A lesson with no time left is listed for you to place by hand.'
                : 'Try: kept whenever the other lessons allow, broken only when nothing else fits.',
            style: Ex.text(size: 13.5, color: kMuted),
          ),
        ],
        const SizedBox(height: 18),
        OutlinedButton.icon(onPressed: () => _copy(day), icon: const Icon(Icons.copy_outlined, size: 18), label: const Text('Copy to other days')),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 22),
          Group(
            title: 'Other rules for ${widget.teacher != null ? 'this teacher' : 'this subject'}',
            children: [
              for (final l in others)
                Item(
                  icon: Icons.event_note_outlined,
                  title: limitWho(s.db, l),
                  meta: '${l.never ? 'Never' : 'Only'} ${limitWhen(s.db, l)} · ${l.strong ? 'Must' : 'Try'}',
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Note('These rules cover days that another rule above already covers. They are kept as they are.', tint: Tint.muted),
          ),
        ],
      ],
    );
  }

  Future<void> _copy(int from) async {
    final others = [
      for (final d in weekdays)
        if (d != from) d,
    ];
    if (others.isEmpty) return;
    final chosen = <int>{...others};
    final yes = await openSheet<bool>(
      context,
      title: 'Copy ${dayNames[from - 1]} to',
      action: 'Copy',
      onAction: (c) async => true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in others)
              Toggle(dayNames[d - 1], on: chosen.contains(d), onTap: () => set(() => chosen.contains(d) ? chosen.remove(d) : chosen.add(d))),
          ],
        ),
      ),
    );
    if (yes != true) return;
    setState(() {
      for (final d in chosen) {
        days![d] = days![from]!.copy();
      }
    });
    toast('Copied to ${chosen.length} day${chosen.length == 1 ? '' : 's'}. Save to keep it.');
  }

  /// Writes what the page says: for each kind of rule one rule with its days, and the times that differ as that rule's own times on those days.
  void _save(SchoolCtx s) {
    for (final d in weekdays) {
      if (days![d]!.empty) {
        setState(() => tab = weekdays.indexOf(d));
        return toast('Tap the times for ${dayNames[d - 1]}, or choose Whole day.', bad: true);
      }
    }
    final store = limitsOf(s) as SyncedLimits;
    for (final mode in [0, 1]) {
      for (final strong in [true, false]) {
        final mine = {
          for (final e in days!.entries)
            if (!e.value.free && e.value.mode == mode && e.value.strong == strong) e.key: e.value,
        };
        final old = managed.where((l) => l.mode == mode && l.strong == strong).firstOrNull;
        if (mine.isEmpty) {
          if (old != null) store.remove(old.id);
          continue;
        }
        final order = mine.keys.toList()..sort();
        final base = mine[order.first]!;
        final id = old?.id ?? hexOf(newId());
        final rule = Limit(
          id: id,
          teacher: widget.teacher,
          subject: widget.subject,
          grade: widget.grade,
          stream: widget.stream,
          mode: mode,
          days: Limit.daysOf(order),
          periods: base.bits,
          strong: strong,
          created: old?.created,
        );
        // an old rule that is not the same any more is changed; a new one is made
        if (old == null) {
          store.add(rule);
        } else if (old.days != rule.days || old.periods != rule.periods) {
          store.edit(rule);
        }
        for (final d in order) {
          final own = mine[d]!.bits, hadOwn = old?.perDay.containsKey(d) ?? false;
          final differs = !mine[d]!.same(base);
          if (differs) {
            if (!hadOwn || old!.perDay[d] != own) store.setDay(id, d, own, what: 'Times of their own on ${dayNames[d - 1]}');
          } else if (hadOwn) {
            store.clearDay(id, d, what: 'Same times on ${dayNames[d - 1]}');
          }
        }
        for (final d in old?.perDay.keys ?? const <int>[]) {
          if (!order.contains(d)) store.clearDay(id, d, what: 'A day without this rule');
        }
      }
    }
    toast('Rules saved.');
    Navigator.of(context).maybePop();
  }
}
