// When someone is free for lessons in a usual week: one row per day with its times, + adds a time to
// several days at once. Saving replaces the whole week (hours.set), on this device's clock.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:eduxal_school/ui/icons.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../data/days.dart';
import '../data/ids.dart';
import '../proto/actions.pb.dart';
import '../screens/office_b_common.dart' show Toggle;
import '../ui/kit.dart';
import '../ui/scope.dart';
import 'online_data.dart';
import 'times.dart';

/// `student`: a student's times; otherwise my own as a teacher.
class FreeTimesPage extends StatelessWidget {
  const FreeTimesPage({super.key, this.student, this.name});
  final String? student;
  final String? name;

  @override
  Widget build(BuildContext context) => SchoolWatch<List<Span>>(
    tables: const {'hours'},
    query: (db, s) => spansOf(db, bytesOf(student ?? s.me)),
    builder: (context, spans) {
      final wide = isWide(context);
      void add() => addTimes(context, spans, (next) => _save(context, next));
      return DrillPage(
        title: 'Free times',
        subtitle: name ?? 'When you can teach',
        fab: AddFab(tooltip: 'Add times', onPressed: add),
        actions: [if (wide) IconButton(tooltip: 'Add times', onPressed: add, icon: const Icon(Icons.add))],
        children: [
          SizedBox(height: wide ? 14 : 0),
          if (spans.isEmpty) ...[
            Note(student == null ? 'Add every time you could teach. You are only offered classes inside them.' : 'Add every time that suits. The more there are, the sooner a class is found.'),
            const SizedBox(height: 14),
          ],
          CardList([
            for (var d = 1; d <= 7; d++)
              _Day(d, [for (final s in spans) if (s.day == d) s], onAdd: () => addTimes(context, spans, (next) => _save(context, next), day: d), onRemove: (gone) => _save(context, without(spans, gone))),
          ]),
          const SizedBox(height: 14),
          Text('On your clock (${myZone.replaceAll('_', ' ')}).', style: Ex.mutedSmall),
        ],
      );
    },
  );

  void _save(BuildContext context, List<Span> spans) {
    final s = School.of(context), holder = bytesOf(student ?? s.me), kind = student == null ? 1 : 0, now = DateTime.now().millisecondsSinceEpoch;
    s.sync.act(
      'hours',
      'set',
      HoursSet(holder: holder, kind: Int64(kind), zone: myZone, rows: [for (final x in spans) HoursSet_RowsItem(day: Int64(x.day), starts: Int64(x.starts), ends: Int64(x.ends))]),
      what: student == null ? 'Set my free times' : 'Set $name\'s free times',
      local: (l) {
        for (final r in s.db.select('SELECT holder, day, starts FROM hours WHERE holder = ?', [holder])) {
          l.remove('hours', r);
        }
        for (final x in spans) {
          l.put('hours', {'holder': holder, 'day': x.day, 'starts': x.starts, 'ends': x.ends, 'kind': kind, 'zone': myZone, 'updated': now});
        }
      },
    );
    done('Free times saved.', offline: !s.sync.online);
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day, this.spans, {required this.onAdd, required this.onRemove});
  final int day;
  final List<Span> spans;
  final VoidCallback onAdd;
  final ValueChanged<Span> onRemove;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
    child: Row(
      children: [
        SizedBox(width: isWide(context) ? 120 : 48, child: Text(isWide(context) ? dayNames[day - 1] : dayNames[day - 1].substring(0, 3), style: Ex.text(size: 15))),
        Expanded(
          child: spans.isEmpty
              ? Text('Not free', style: Ex.text(size: 14, color: kMuted))
              : Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final s in spans)
                      Container(
                        padding: const EdgeInsets.only(left: 12),
                        decoration: BoxDecoration(color: Tint.teal.bg, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${hm(s.starts)}–${hm(s.ends)}', style: Ex.text(size: 13.5, weight: FontWeight.w600, color: Tint.teal.fg)),
                            IconButton(
                              tooltip: 'Remove ${dayNames[day - 1]} ${hm(s.starts)}',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => onRemove(s),
                              icon: Icon(Icons.close, size: 15, color: Tint.teal.fg),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        IconButton(tooltip: 'Add a time on ${dayNames[day - 1]}', onPressed: onAdd, icon: const Icon(Icons.add, size: 20, color: kMuted)),
      ],
    ),
  );
}

/// Sheet: some days, from, to.
Future<void> addTimes(BuildContext context, List<Span> now, ValueChanged<List<Span>> save, {int? day}) async {
  final days = {?day};
  var from = 18 * 60, to = 20 * 60;
  DropdownButtonFormField<int> pick(String label, int value, Iterable<int> options, ValueChanged<int> onChanged) => DropdownButtonFormField<int>(
    key: ValueKey('$label$value'),
    initialValue: value,
    isExpanded: true,
    menuMaxHeight: 320,
    decoration: InputDecoration(labelText: label),
    items: [for (final m in options) DropdownMenuItem(value: m, child: Text(hm(m)))],
    onChanged: (v) => onChanged(v!),
  );
  await openSheet<void>(
    context,
    title: 'Add free times',
    action: 'Add',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (var d = 1; d <= 7; d++) Toggle(dayNames[d - 1].substring(0, 3), on: days.contains(d), onTap: () => set(() => days.contains(d) ? days.remove(d) : days.add(d)))],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: pick('From', from, [for (var m = 0; m < 1440; m += 30) m], (v) => set(() {
                  from = v;
                  if (to <= from) to = from + 60 > 1440 ? 1440 : from + 60;
                })),
              ),
              const SizedBox(width: 12),
              Expanded(child: pick('To', to, [for (var m = from + 30; m <= 1440; m += 30) m], (v) => set(() => to = v))),
            ],
          ),
        ],
      ),
    ),
    onAction: (c) async {
      if (days.isEmpty) {
        toast('Pick at least one day.', bad: true);
        return;
      }
      save(tidy([...now, for (final d in days) Span(d, from, to)]));
    },
  );
}
