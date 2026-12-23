// Small pieces the Children screens share: date words, the phone's round child avatars and the
// desktop's child tabs, a table card (desktop tables with column headings, stacked rows on
// phones), the attendance month calendar, the week timetable grid, radio choices for sheets,
// and calling a teacher.

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:url_launcher/url_launcher.dart';
import 'package:eduxal_school/ui/icons.dart';

import '../data/days.dart';
import '../ui/kit.dart';
import '../data/ids.dart';
import '../ui/scope.dart';
import '../ui/photo.dart';
import 'children_data.dart';

const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

DateTime _at(int ms, {bool utc = false}) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: utc);

/// "Wednesday 7 January" (attendance days are UTC midnights).
String longDay(int ms, {bool utc = false}) => DateFormat('EEEE d MMMM').format(_at(ms, utc: utc));

/// "7 January".
String dayMonth(int ms, {bool utc = false}) => DateFormat('d MMMM').format(_at(ms, utc: utc));

/// "13 Jan", or "Today" / "Yesterday".
String shortDay(int ms) {
  final d = _at(ms);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(d.year, d.month, d.day);
  final diff = today.difference(that).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff > 1 && diff < 7) return DateFormat('EEE').format(d);
  return DateFormat('d MMM').format(d);
}

String clock(int minutes) => '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

String score(int s, int m) => '$s / $m';

// ---------- child switcher ----------

/// Phone: round avatars with the first name under them.
class KidAvatars extends StatelessWidget {
  const KidAvatars({super.key, required this.kids, required this.selected, required this.onPick});
  final List<Kid> kids;
  final String? selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Children',
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
      child: Row(
        children: [
          for (final k in kids)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: _Avatar(kid: k, on: k.id == selected, onTap: () => onPick(k.id)),
            ),
        ],
      ),
    ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.kid, required this.on, required this.onTap});
  final Kid kid;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: on,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 68,
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: on ? Ex.ink : Colors.transparent, width: 2),
              ),
              child: School.of(context).db.value('SELECT photo FROM students WHERE id = ?', [bytesOf(kid.id)]) != null
                  ? StudentPhoto(student: kid.id, name: kid.name, size: 52)
                  : Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: on ? const Color(0xFFCFF3EC) : const Color(0xFFEEF0F6)),
                      child: Text(kid.first.isEmpty ? '?' : kid.first[0].toUpperCase(), style: Ex.heading(size: 20, weight: FontWeight.w800)),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              kid.first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Ex.text(size: 13, weight: on ? FontWeight.w700 : FontWeight.w500, color: on ? Ex.ink : kMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Desktop: tabs with the name and class, underlined when chosen.
class KidTabs extends StatelessWidget {
  const KidTabs({super.key, required this.kids, required this.selected, required this.onPick});
  final List<Kid> kids;
  final String? selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: kCardBorder)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final k in kids)
            Padding(
              padding: const EdgeInsets.only(right: 28),
              child: InkWell(
                onTap: () => onPick(k.id),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(2, 8, 2, 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: k.id == selected ? Ex.ink : Colors.transparent, width: 3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        k.first,
                        style: Ex.text(size: 15, weight: k.id == selected ? FontWeight.w700 : FontWeight.w500, color: k.id == selected ? Ex.ink : kMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(k.cls, style: Ex.text(size: 12.5, color: kMuted)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

// ---------- tables ----------

class Col {
  const Col(this.label, [this.flex = 1, this.end = false]);
  final String label;
  final int flex;

  /// Right-aligned (amounts).
  final bool end;
}

/// A titled table. Desktop: column headings and one line per row. Phone: stacked rows with the
/// first cell as the title and the rest under it.
class TableCard extends StatelessWidget {
  const TableCard({
    super.key,
    required this.title,
    required this.cols,
    required this.rows,
    this.onTap,
    this.empty,
    this.top = 22,
    this.icon = Icons.description_outlined,
    this.tints,
  });
  final String title;
  final List<Col> cols;
  final List<List<String>> rows;
  final void Function(int i)? onTap;
  final String? empty;
  final double top;
  final IconData icon;

  /// Per-row tint for the phone icon.
  final List<Tint>? tints;

  @override
  Widget build(BuildContext context) {
    if (!isWide(context)) {
      return Group(
        title: title,
        top: top,
        empty: empty,
        children: [
          for (var i = 0; i < rows.length; i++)
            Item(
              icon: icon,
              tint: tints?[i] ?? Tint.ink,
              title: rows[i].first,
              meta: [for (var j = 1; j < rows[i].length - (cols.last.end ? 1 : 0); j++) rows[i][j]].where((x) => x.isNotEmpty).join(' · '),
              right: cols.last.end ? rows[i].last : null,
              rightTint: Tint.ink,
              onTap: onTap == null ? null : () => onTap!(i),
            ),
        ],
      );
    }
    Widget line(List<String> cells, {bool head = false}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var j = 0; j < cols.length; j++) ...[
          if (j > 0) const SizedBox(width: 12),
          Expanded(
            flex: cols[j].flex,
            child: Text(
              cells[j],
              softWrap: !head,
              overflow: head ? TextOverflow.fade : null,
              textAlign: cols[j].end ? TextAlign.right : TextAlign.left,
              style: head
                  ? Ex.text(size: 12, weight: FontWeight.w700, color: kMuted)
                  : Ex.text(size: 14, weight: j == 0 ? FontWeight.w600 : FontWeight.w400, color: j == 0 ? Ex.ink : kBody, height: 1.4),
            ),
          ),
        ],
        if (onTap != null && !head)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.chevron_right, size: 18, color: Ex.faint),
          ),
        if (onTap != null && head) const SizedBox(width: 26),
      ],
    );
    return Group(
      title: title,
      top: top,
      empty: empty,
      children: rows.isEmpty
          ? const []
          : [
              Container(
                color: const Color(0xFFF8F7F2),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: line([for (final c in cols) c.label.toUpperCase()], head: true),
              ),
              for (var i = 0; i < rows.length; i++)
                InkWell(
                  onTap: onTap == null ? null : () => onTap!(i),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: line(rows[i])),
                ),
            ],
    );
  }
}

// ---------- calendar ----------

class _CellStyle {
  const _CellStyle(this.bg, this.fg, {this.border, this.bold = false});
  final Color bg;
  final Color fg;
  final Color? border;
  final bool bold;
}

const _cTeal = _CellStyle(Color(0xFFE0F5F1), Color(0xFF00574D));
const _cRed = _CellStyle(Color(0xFFFDECEA), Color(0xFFB42318), bold: true);
const _cAmber = _CellStyle(Color(0xFFFFF4E0), Color(0xFF8A5300), bold: true);
const _cOff = _CellStyle(Color(0xFFF2F1EC), kMuted);
const _cOn = _CellStyle(Color(0xFFE0F5F1), Color(0xFF00574D), border: Color(0xFF00897B), bold: true);
const _cPlain = _CellStyle(Ex.white, Ex.ink, border: kCardBorder);

Widget _cell(String t, String s, _CellStyle st, {double minHeight = 48}) => Container(
  constraints: BoxConstraints(minHeight: minHeight),
  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
  decoration: BoxDecoration(
    color: st.bg,
    borderRadius: BorderRadius.circular(10),
    border: st.border == null ? null : Border.all(color: st.border!, width: 1.5),
  ),
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        t,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Ex.text(size: 13, weight: st.bold ? FontWeight.w700 : FontWeight.w600, color: st.fg),
      ),
      if (s.isNotEmpty)
        Text(
          s,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Ex.text(size: 11, color: st.fg),
        ),
    ],
  ),
);

/// School days of one month (the school's teaching days). Days with no mark are present; future days and
/// days outside the term are grey.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({super.key, required this.month, required this.marks, required this.from, required this.onMonth});
  final DateTime month;
  final List<Mark> marks;

  /// First school day counted (term start).
  final int from;
  final ValueChanged<int> onMonth;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final byDay = {for (final m in marks) m.day: m};
    final today = todayUtc();
    final first = DateTime.utc(month.year, month.month, 1);
    final days = <DateTime>[];
    for (var d = first; d.month == month.month; d = d.add(const Duration(days: 1))) {
      if (isSchoolDay(d)) days.add(d);
    }
    final cols = teachingWeekdays();
    final lead = days.isEmpty ? 0 : cols.indexOf(days.first.weekday).clamp(0, cols.length);
    final cells = <Widget>[
      for (final w in [for (final d in cols) weekdays[d - 1].substring(0, 3)])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            w,
            textAlign: TextAlign.center,
            style: Ex.text(size: 12, weight: FontWeight.w700, color: kMuted),
          ),
        ),
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (final d in days) _dayCell(d, byDay[d.millisecondsSinceEpoch], today, wide),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: GroupTitle(DateFormat('MMMM y').format(month))),
              IconButton(tooltip: 'Previous month', visualDensity: VisualDensity.compact, onPressed: () => onMonth(-1), icon: const Icon(Icons.chevron_left)),
              IconButton(
                tooltip: 'Next month',
                visualDensity: VisualDensity.compact,
                onPressed: DateTime(month.year, month.month + 1).isAfter(DateTime.now()) ? null : () => onMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Ex.white,
              border: Border.all(color: kCardBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - (cols.length - 1) * 6) / cols.length;
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final c in cells) SizedBox(width: w, child: c)],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(DateTime d, Mark? m, int today, bool wide) {
    final ms = d.millisecondsSinceEpoch;
    final n = '${d.day}';
    if (m != null) {
      final words = m.status == 1
          ? 'Late'
          : m.status == 3
          ? 'Sick'
          : m.status == 2
          ? 'Excused'
          : m.status == 4
          ? 'Left early'
          : 'Absent';
      return _cell(n, words, m.status == 1 || m.status == 4 ? _cAmber : _cRed);
    }
    if (ms == today) return _cell(n, 'Today', _cOn);
    if (ms > today || ms < from - day) return _cell(n, '', _cOff);
    return _cell(n, wide ? 'Present' : '', _cTeal);
  }
}

// ---------- week grid ----------

/// The class's week: periods down, the teaching days across; breaks and lunch span the row.
class WeekGrid extends StatelessWidget {
  const WeekGrid({super.key, required this.week});
  final Week week;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final mins = now.hour * 60 + now.minute;
    final wd = now.weekday;
    final byCell = <String, Slot>{};
    for (final s in week.slots) {
      byCell['${s.day}:${s.period}'] = s;
    }
    Widget head(String t, bool on) => Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(color: on ? Ex.ink : null, borderRadius: BorderRadius.circular(8)),
      child: Text(
        t,
        textAlign: TextAlign.center,
        style: Ex.text(size: 12, weight: FontWeight.w700, color: on ? Colors.white : kMuted),
      ),
    );
    final rows = <Widget>[
      Row(
        children: [
          const SizedBox(width: 56),
          for (final d in teachingWeekdays()) ...[const SizedBox(width: 6), Expanded(child: head(weekdays[d - 1].substring(0, 3), d == wd))],
        ],
      ),
    ];
    for (final p in week.periods) {
      final time = SizedBox(
        width: 56,
        child: Padding(
          padding: const EdgeInsets.only(right: 6, top: 4),
          child: Text(
            clock(p.starts),
            textAlign: TextAlign.right,
            style: Ex.text(size: 12, color: kMuted),
          ),
        ),
      );
      if (p.kind != 0) {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              time,
              const SizedBox(width: 6),
              Expanded(child: _cell(p.kind == 2 ? 'Lunch' : p.kind == 1 ? 'Break' : p.name, '', _cOff, minHeight: 34)),
            ],
          ),
        );
        continue;
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            time,
            for (final d in teachingWeekdays()) ...[
              const SizedBox(width: 6),
              Expanded(
                child: Builder(
                  builder: (_) {
                    final s = byCell['$d:${p.id}'];
                    if (s == null) return _cell('', '', _cOff);
                    final on = d == wd && p.starts <= mins && mins < p.ends;
                    return Tooltip(
                      message: [s.subject, if (s.teacher.isNotEmpty) s.teacher, ?s.room].join(' · '),
                      child: _cell(shortSubject(s.subject), s.room ?? '', on ? _cOn : _cPlain),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: EdgeInsets.only(bottom: 8), child: GroupTitle('This week')),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Ex.white,
              border: Border.all(color: kCardBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 6), child: r)],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- choices in sheets ----------

/// One radio choice: a bordered row with a name and a line under it.
class Choice extends StatelessWidget {
  const Choice({super.key, required this.title, this.meta, required this.on, required this.onTap});
  final String title;
  final String? meta;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: on ? const Color(0xFFEEF0F6) : Ex.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: on ? Ex.ink : kCardBorder, width: on ? 1.5 : 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20, color: on ? Ex.ink : Ex.faint),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Ex.text(size: 15, weight: FontWeight.w600)),
                    if (meta != null && meta!.isNotEmpty) Text(meta!, style: Ex.text(size: 13, color: kMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- calling ----------

/// Asks first, then opens the phone app. Calls are not made through Eduxal.
Future<void> callTeacher(BuildContext context, String name, String phone) async {
  if (phone.isEmpty) {
    toast('The school has not shared a number for $name.');
    return;
  }
  final ok = await confirm(context, title: 'Call $name?', body: 'Number: $phone\n\nThis opens your phone app. Calls are not made through Eduxal.', yes: 'Call');
  if (!ok) return;
  final launched = await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));
  if (!launched) toast('This device cannot make calls. The number is $phone.');
}

/// Rows in a desktop side rail use the stacked phone layout (title over details), so they are not
/// squeezed into one line at 360 px. Callbacks inside should use the page's context.
Widget railRows(BuildContext context, Widget child) {
  if (!isWide(context)) return child;
  final mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(size: Size(Ex.wide - 1, mq.size.height)),
    child: child,
  );
}

List<Widget> railOf(BuildContext context, List<Widget> xs) => [railRows(context, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: xs))];

/// "17 Dec".
String dMon(int ms, {bool utc = false}) => DateFormat('d MMM').format(_at(ms, utc: utc));

/// A subject name short enough for a timetable cell (the full name is in the tooltip).
String shortSubject(String name) {
  const known = {
    'Mathematics': 'Maths',
    'Integrated Science': 'Science',
    'Social Studies': 'Social',
    'Christian Religious Education': 'CRE',
    'Islamic Religious Education': 'IRE',
    'Creative Arts': 'Art',
    'Physical Education': 'PE',
    'Pre-Technical Studies': 'Pre-Tech',
    'Agriculture and Nutrition': 'Agriculture',
  };
  final k = known[name];
  if (k != null) return k;
  return name.length > 11 ? name.split(' ').first : name;
}
