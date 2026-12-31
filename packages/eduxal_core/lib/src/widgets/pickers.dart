// The app's own pickers for dates and times (no stock date or time dialogs): a month calendar where month and year are chosen quickly,
// today is marked and days out of range are quiet; a range version; a time by hour and minute that can also be typed; and date and time
// together. On wide screens each opens as a popover under its field, on phones as a sheet. Each `pick…` function takes the context of the
// control that was tapped (use a [Builder] when the control is the whole page) and resolves with the choice, or null.

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import '../theme.dart';
import 'controls.dart';
import 'popover.dart';

final _dayFmt = DateFormat('d MMM y');
final _dayTimeFmt = DateFormat('d MMM y, HH:mm');
final _monthFmt = DateFormat('MMMM y');
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
bool _same(DateTime? a, DateTime? b) => a != null && b != null && a.year == b.year && a.month == b.month && a.day == b.day;

/// "8 Mar 2026".
String dayWords(DateTime d) => _dayFmt.format(d);

/// "8 Mar 2026, 14:30".
String dayTimeWords(DateTime d) => _dayTimeFmt.format(d);

/// "08:30".
String clockWords(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

// ---------------------------------------------------------------------------------------------------------------------------------
// The calendar

/// A month calendar. In single mode [selected] is marked and a tap calls [onPick]; with [rangeStart]/[rangeEnd] the days between are
/// banded. Month and year are chosen by tapping the title (months, then years), or with the arrows.
class ExCalendar extends StatefulWidget {
  const ExCalendar({super.key, this.selected, this.rangeStart, this.rangeEnd, required this.first, required this.last, required this.onPick, this.shown});
  final DateTime? selected;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;
  final DateTime first;
  final DateTime last;
  final ValueChanged<DateTime> onPick;

  /// The month to show first (the chosen day's, else today's).
  final DateTime? shown;
  @override
  State<ExCalendar> createState() => _ExCalendarState();
}

enum _View { days, months, years }

class _ExCalendarState extends State<ExCalendar> {
  late DateTime _at;
  _View _view = _View.days;

  DateTime get _first => _day(widget.first);
  DateTime get _last => _day(widget.last);

  @override
  void initState() {
    super.initState();
    final s = widget.shown ?? widget.selected ?? widget.rangeStart ?? DateTime.now();
    _at = _clampMonth(DateTime(s.year, s.month));
  }

  DateTime _clampMonth(DateTime m) {
    final lo = DateTime(_first.year, _first.month);
    final hi = DateTime(_last.year, _last.month);
    if (m.isBefore(lo)) return lo;
    if (m.isAfter(hi)) return hi;
    return m;
  }

  bool get _canPrev => DateTime(_at.year, _at.month).isAfter(DateTime(_first.year, _first.month));
  bool get _canNext => DateTime(_at.year, _at.month).isBefore(DateTime(_last.year, _last.month));

  void _go(int by) => setState(() => _at = _clampMonth(DateTime(_at.year, _at.month + by)));

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 120),
      alignment: Alignment.topCenter,
      child: switch (_view) {
        _View.days => _days(context),
        _View.months => _monthsView(context),
        _View.years => _yearsView(context),
      },
    );
  }

  Widget _head({required String title, required String tip, required VoidCallback onTitle, required VoidCallback? prev, required VoidCallback? next, String prevTip = 'Previous month', String nextTip = 'Next month'}) => Row(
    children: [
      _Arrow(icon: LucideIcons.chevronLeft, tip: prevTip, onTap: prev),
      Expanded(
        child: Semantics(
          button: true,
          label: tip,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: Rad.b,
            onTap: onTitle,
            child: SizedBox(
              height: kControl,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ex.heading(size: 15.5))),
                  const SizedBox(width: 4),
                  const Icon(LucideIcons.chevronsUpDown, size: 15, color: Ex.muted),
                ],
              ),
            ),
          ),
        ),
      ),
      _Arrow(icon: LucideIcons.chevronRight, tip: nextTip, onTap: next),
    ],
  );

  Widget _days(BuildContext context) {
    final lead = DateTime(_at.year, _at.month).weekday - 1; // Monday first
    final count = DateUtils.getDaysInMonth(_at.year, _at.month);
    final rows = ((lead + count) / 7).ceil();
    final today = _day(DateTime.now());
    final a = widget.rangeStart;
    final b = widget.rangeEnd;
    final h = isWide(context) ? 38.0 : 44.0;
    return Column(
      key: const ValueKey('days'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(title: _monthFmt.format(_at), tip: 'Choose month and year', onTitle: () => setState(() => _view = _View.months), prev: _canPrev ? () => _go(-1) : null, next: _canNext ? () => _go(1) : null),
        Row(
          children: [
            for (final w in _weekdays) Expanded(child: Center(child: Text(w, style: Ex.text(size: 11.5, weight: FontWeight.w600, color: Ex.muted)))),
          ],
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          SizedBox(
            height: h,
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: () {
                      final n = r * 7 + c - lead + 1;
                      if (n < 1 || n > count) return const SizedBox.shrink();
                      final d = DateTime(_at.year, _at.month, n);
                      final ok = !d.isBefore(_first) && !d.isAfter(_last);
                      final sel = _same(d, widget.selected) || _same(d, a) || _same(d, b);
                      final inside = a != null && b != null && !d.isBefore(a) && !d.isAfter(b);
                      final isToday = _same(d, today);
                      return Semantics(
                        button: true,
                        enabled: ok,
                        selected: sel,
                        label: DateFormat('EEEE d MMMM y').format(d) + (isToday ? ', today' : ''),
                        excludeSemantics: true,
                        onTap: ok ? () => widget.onPick(d) : null,
                        child: InkWell(
                          borderRadius: Rad.b,
                          onTap: ok ? () => widget.onPick(d) : null,
                          child: Container(
                            margin: EdgeInsets.symmetric(vertical: 1, horizontal: inside && !sel ? 0 : 1),
                            decoration: BoxDecoration(
                              color: sel ? Ex.ink : (inside ? Ex.tealSoft : Colors.transparent),
                              borderRadius: BorderRadius.circular(inside && !sel ? 0 : Rad.button),
                              border: isToday && !sel ? Border.all(color: Ex.teal, width: 1.5) : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$n',
                              style: Ex.text(size: 14, weight: sel || isToday ? FontWeight.w700 : FontWeight.w400, color: sel ? Colors.white : (ok ? (isToday ? Ex.tealInk : Ex.ink) : Ex.line3)),
                            ),
                          ),
                        ),
                      );
                    }(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _monthsView(BuildContext context) {
    final lo = DateTime(_first.year, _first.month);
    final hi = DateTime(_last.year, _last.month);
    return Column(
      key: const ValueKey('months'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(
          title: '${_at.year}',
          tip: 'Choose year',
          onTitle: () => setState(() => _view = _View.years),
          prev: _at.year > _first.year ? () => setState(() => _at = DateTime(_at.year - 1, _at.month)) : null,
          next: _at.year < _last.year ? () => setState(() => _at = DateTime(_at.year + 1, _at.month)) : null,
          prevTip: 'Previous year',
          nextTip: 'Next year',
        ),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.0,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (var m = 1; m <= 12; m++)
              _Cell(
                label: _months[m - 1],
                on: _at.month == m,
                ok: !DateTime(_at.year, m).isBefore(lo) && !DateTime(_at.year, m).isAfter(hi),
                now: DateTime.now().year == _at.year && DateTime.now().month == m,
                onTap: () => setState(() {
                  _at = DateTime(_at.year, m);
                  _view = _View.days;
                }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _yearsView(BuildContext context) {
    final years = [for (var y = _first.year; y <= _last.year; y++) y];
    return _Years(
      key: const ValueKey('years'),
      years: years,
      chosen: _at.year,
      now: DateTime.now().year,
      onPick: (y) => setState(() {
        _at = _clampMonth(DateTime(y, _at.month));
        _view = _View.months;
      }),
    );
  }
}

class _Years extends StatefulWidget {
  const _Years({super.key, required this.years, required this.chosen, required this.now, required this.onPick});
  final List<int> years;
  final int chosen;
  final int now;
  final ValueChanged<int> onPick;
  @override
  State<_Years> createState() => _YearsState();
}

class _YearsState extends State<_Years> {
  late final ScrollController _c;
  static const _rowH = 44.0;

  @override
  void initState() {
    super.initState();
    final i = widget.years.indexOf(widget.chosen);
    final row = i < 0 ? 0 : i ~/ 3;
    _c = ScrollController(initialScrollOffset: (row - 1).clamp(0, 1 << 20) * _rowH);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _rowH * 5 + 8,
    child: GridView.builder(
      controller: _c,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisExtent: _rowH, crossAxisSpacing: 4),
      itemCount: widget.years.length,
      itemBuilder: (c, i) {
        final y = widget.years[i];
        return _Cell(label: '$y', on: y == widget.chosen, ok: true, now: y == widget.now, onTap: () => widget.onPick(y));
      },
    ),
  );
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.on, required this.ok, required this.onTap, this.now = false});
  final String label;
  final bool on;
  final bool ok;
  final bool now;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    enabled: ok,
    label: label,
    excludeSemantics: true,
    onTap: ok ? onTap : null,
    child: InkWell(
      borderRadius: Rad.b,
      onTap: ok ? onTap : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: on ? Ex.ink : Colors.transparent, borderRadius: Rad.b, border: now && !on ? Border.all(color: Ex.teal, width: 1.5) : null),
        child: Text(label, style: Ex.text(size: 14, weight: on || now ? FontWeight.w700 : FontWeight.w400, color: on ? Colors.white : (ok ? Ex.ink : Ex.line3))),
      ),
    ),
  );
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.tip, required this.onTap});
  final IconData icon;
  final String tip;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ExHint(
    message: tip,
    child: Semantics(
      button: true,
      enabled: onTap != null,
      label: tip,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: Rad.b,
        onTap: onTap,
        child: SizedBox(width: kControl, height: kControl, child: Icon(icon, size: 20, color: onTap == null ? Ex.line3 : Ex.ink)),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Date

/// A panel's padding: tight in a popover, roomy in a sheet.
EdgeInsets _pad(BuildContext c) => isWide(c) ? const EdgeInsets.fromLTRB(10, 4, 10, 10) : const EdgeInsets.fromLTRB(20, 0, 20, 16);

/// Asks for one day. A tap on a day chooses it. Days before [first] and after [last] are quiet and cannot be tapped.
Future<DateTime?> pickDate(BuildContext anchor, {DateTime? initial, required DateTime first, required DateTime last, String title = 'Date', bool today = true}) => showExChooser<DateTime>(
  anchor,
  title: title,
  width: 320,
  maxHeight: 430,
  builder: (c) => _DatePanel(initial: initial, first: first, last: last, today: today),
);

class _DatePanel extends StatelessWidget {
  const _DatePanel({required this.initial, required this.first, required this.last, required this.today});
  final DateTime? initial;
  final DateTime first;
  final DateTime last;
  final bool today;
  @override
  Widget build(BuildContext context) {
    final now = _day(DateTime.now());
    final canToday = today && !now.isBefore(_day(first)) && !now.isAfter(_day(last));
    return SingleChildScrollView(
      padding: _pad(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExCalendar(selected: initial, first: first, last: last, onPick: (d) => Navigator.of(context).pop(d)),
          if (canToday) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => Navigator.of(context).pop(now), child: const Text('Today'))),
        ],
      ),
    );
  }
}

/// Asks for a span of days: tap the first day, then the last; Apply returns them. A few quick spans sit under the calendar.
Future<DateTimeRange?> pickDateRange(BuildContext anchor, {DateTimeRange? initial, required DateTime first, required DateTime last, String title = 'Dates'}) => showExChooser<DateTimeRange>(
  anchor,
  title: title,
  width: 320,
  maxHeight: 520,
  builder: (c) => _RangePanel(initial: initial, first: first, last: last),
);

class _RangePanel extends StatefulWidget {
  const _RangePanel({required this.initial, required this.first, required this.last});
  final DateTimeRange? initial;
  final DateTime first;
  final DateTime last;
  @override
  State<_RangePanel> createState() => _RangePanelState();
}

class _RangePanelState extends State<_RangePanel> {
  DateTime? _a;
  DateTime? _b;
  bool _picking = false; // the first day is chosen, the last is next

  @override
  void initState() {
    super.initState();
    _a = widget.initial?.start;
    _b = widget.initial?.end;
  }

  void _tap(DateTime d) => setState(() {
    if (!_picking || _a == null) {
      _a = d;
      _b = null;
      _picking = true;
    } else if (d.isBefore(_a!)) {
      _a = d;
    } else {
      _b = d;
      _picking = false;
    }
  });

  void _set(DateTime a, DateTime b) {
    final lo = _day(widget.first), hi = _day(widget.last);
    final s = a.isBefore(lo) ? lo : a;
    final e = b.isAfter(hi) ? hi : b;
    setState(() {
      _a = s;
      _b = e;
      _picking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = _day(DateTime.now());
    final text = _a == null
        ? 'Tap the first day'
        : _b == null
        ? '${dayWords(_a!)} to …'
        : '${dayWords(_a!)} to ${dayWords(_b!)}';
    return SingleChildScrollView(
      padding: _pad(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExCalendar(rangeStart: _a, rangeEnd: _b, first: widget.first, last: widget.last, onPick: _tap, shown: _a),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              ExChip(label: 'Last 7 days', onTap: () => _set(now.subtract(const Duration(days: 6)), now)),
              ExChip(label: 'Last 30 days', onTap: () => _set(now.subtract(const Duration(days: 29)), now)),
              ExChip(label: 'This month', onTap: () => _set(DateTime(now.year, now.month), now)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(text, style: Ex.text(size: 13.5, weight: FontWeight.w600, color: Ex.muted))),
              const SizedBox(width: 8),
              FilledButton(onPressed: _a == null ? null : () => Navigator.of(context).pop(DateTimeRange(start: _a!, end: _b ?? _a!)), child: const Text('Apply')),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Time

/// Asks for a time of day by hour and minute: tap an hour and a minute, or type it (0830 or 8:30). 24-hour clock.
Future<TimeOfDay?> pickTime(BuildContext anchor, {TimeOfDay? initial, String title = 'Time', int step = 5}) => showExChooser<TimeOfDay>(
  anchor,
  title: title,
  width: 320,
  maxHeight: 520,
  builder: (c) => TimePanel(initial: initial ?? TimeOfDay.now(), step: step, onDone: (t) => Navigator.of(c).pop(t)),
);

/// The time panel itself: a typed box, a grid of hours and a grid of minutes, and OK.
class TimePanel extends StatefulWidget {
  const TimePanel({super.key, required this.initial, required this.onDone, this.step = 5, this.doneLabel = 'OK'});
  final TimeOfDay initial;
  final ValueChanged<TimeOfDay> onDone;
  final int step;
  final String doneLabel;
  @override
  State<TimePanel> createState() => _TimePanelState();
}

class _TimePanelState extends State<TimePanel> {
  late int _h = widget.initial.hour;
  late int _m = widget.initial.minute;
  late final _ctl = TextEditingController(text: clockWords(widget.initial));
  String? _error;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _show() {
    final t = clockWords(TimeOfDay(hour: _h, minute: _m));
    _ctl.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }

  void _typed(String v) {
    final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
    int? h, m;
    if (digits.length == 4) {
      h = int.parse(digits.substring(0, 2));
      m = int.parse(digits.substring(2));
    } else if (digits.length == 3) {
      h = int.parse(digits.substring(0, 1));
      m = int.parse(digits.substring(1));
    } else if (digits.length <= 2 && v.contains(':') && digits.isNotEmpty) {
      h = int.parse(digits);
      m = 0;
    }
    setState(() {
      if (h != null && m != null && h < 24 && m < 60) {
        _h = h;
        _m = m;
        _error = null;
      } else {
        _error = digits.length >= 3 ? 'Use hours 00 to 23 and minutes 00 to 59.' : null;
      }
    });
  }

  bool get _valid => _error == null;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final cell = wide ? 36.0 : 44.0;
    Widget grid(int n, int Function(int) value, bool Function(int) on, void Function(int) tap) => LayoutBuilder(
      builder: (context, box) => Wrap(
      children: [
        for (var i = 0; i < n; i++)
          SizedBox(
            width: (box.maxWidth / 6).floorToDouble(),
            height: cell,
            child: Semantics(
              button: true,
              selected: on(i),
              label: value(i).toString().padLeft(2, '0'),
              excludeSemantics: true,
              onTap: () => tap(i),
              child: InkWell(
                borderRadius: Rad.b,
                onTap: () => tap(i),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: on(i) ? Ex.ink : Colors.transparent, borderRadius: Rad.b),
                  child: Text(value(i).toString().padLeft(2, '0'), style: Ex.text(size: 14, weight: on(i) ? FontWeight.w700 : FontWeight.w400, color: on(i) ? Colors.white : Ex.ink)),
                ),
              ),
            ),
          ),
      ],
    ),
    );
    final steps = 60 ~/ widget.step;
    return SingleChildScrollView(
      padding: _pad(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExTextField(
            controller: _ctl,
            autofocus: wide,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: Ex.heading(size: 22),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9:]')), LengthLimitingTextInputFormatter(5)],
            decoration: InputDecoration(hintText: 'HH:MM', errorText: _error),
            onChanged: _typed,
            onSubmitted: (_) {
              if (_valid) widget.onDone(TimeOfDay(hour: _h, minute: _m));
            },
          ),
          const SizedBox(height: 10),
          Text('HOUR', style: Ex.text(size: 11.5, weight: FontWeight.w700, color: Ex.muted).copyWith(letterSpacing: 0.6)),
          grid(24, (i) => i, (i) => i == _h, (i) => setState(() {
            _h = i;
            _error = null;
            _show();
          })),
          const SizedBox(height: 6),
          Text('MINUTE', style: Ex.text(size: 11.5, weight: FontWeight.w700, color: Ex.muted).copyWith(letterSpacing: 0.6)),
          grid(steps, (i) => i * widget.step, (i) => i * widget.step == _m, (i) => setState(() {
            _m = i * widget.step;
            _error = null;
            _show();
          })),
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: _valid ? () => widget.onDone(TimeOfDay(hour: _h, minute: _m)) : null, child: Text(widget.doneLabel))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Date and time together

/// Asks for a day, then the time on it, in one panel (the calendar first, then the hour and minute).
Future<DateTime?> pickDateTime(BuildContext anchor, {DateTime? initial, required DateTime first, required DateTime last, String title = 'Date and time'}) => showExChooser<DateTime>(
  anchor,
  title: title,
  width: 320,
  maxHeight: 560,
  builder: (c) => _DateTimePanel(initial: initial ?? DateTime.now(), first: first, last: last),
);

class _DateTimePanel extends StatefulWidget {
  const _DateTimePanel({required this.initial, required this.first, required this.last});
  final DateTime initial;
  final DateTime first;
  final DateTime last;
  @override
  State<_DateTimePanel> createState() => _DateTimePanelState();
}

class _DateTimePanelState extends State<_DateTimePanel> {
  DateTime? _d;

  @override
  Widget build(BuildContext context) {
    if (_d == null) {
      return SingleChildScrollView(
        padding: _pad(context),
        child: ExCalendar(selected: widget.initial, first: widget.first, last: widget.last, onPick: (d) => setState(() => _d = d)),
      );
    }
    final d = _d!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: () => setState(() => _d = null), icon: const Icon(LucideIcons.chevronLeft, size: 16), label: Text(dayWords(d))),
          ),
        ),
        Flexible(
          child: TimePanel(
            initial: TimeOfDay.fromDateTime(widget.initial),
            onDone: (t) => Navigator.of(context).pop(DateTime(d.year, d.month, d.day, t.hour, t.minute)),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Fields

/// A field that shows a day and opens the calendar. [onChanged] gets the day chosen (midnight, local).
class ExDateField extends StatelessWidget {
  const ExDateField({super.key, required this.label, required this.value, required this.onChanged, this.first, this.last, this.hint = 'Choose a day', this.enabled = true, this.showLabel = true, this.error, this.format, this.onClear});
  final String label;
  final VoidCallback? onClear;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? first;
  final DateTime? last;
  final String hint;
  final bool enabled;
  final bool showLabel;
  final String? error;
  final String Function(DateTime)? format;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ExField(
      label: label,
      text: value == null ? null : (format ?? dayWords)(value!),
      hint: hint,
      trailing: LucideIcons.calendar,
      enabled: enabled,
      showLabel: showLabel,
      error: error,
      onClear: onClear,
      onTap: (box) async {
        final d = await pickDate(box, initial: value, first: first ?? DateTime(now.year - 10), last: last ?? DateTime(now.year + 10), title: label);
        if (d != null) onChanged(d);
      },
    );
  }
}

/// A field that shows a time and opens the time panel.
class ExTimeField extends StatelessWidget {
  const ExTimeField({super.key, required this.label, required this.value, required this.onChanged, this.hint = 'Choose a time', this.enabled = true, this.showLabel = true, this.error});
  final String label;
  final TimeOfDay? value;
  final ValueChanged<TimeOfDay> onChanged;
  final String hint;
  final bool enabled;
  final bool showLabel;
  final String? error;
  @override
  Widget build(BuildContext context) => ExField(
    label: label,
    text: value == null ? null : clockWords(value!),
    hint: hint,
    trailing: LucideIcons.clock,
    enabled: enabled,
    showLabel: showLabel,
    error: error,
    onTap: (box) async {
      final t = await pickTime(box, initial: value, title: label);
      if (t != null) onChanged(t);
    },
  );
}

/// A field that shows a day and time and opens the calendar, then the time.
class ExDateTimeField extends StatelessWidget {
  const ExDateTimeField({super.key, required this.label, required this.value, required this.onChanged, this.first, this.last, this.hint = 'Choose a day and time', this.enabled = true, this.showLabel = true, this.error});
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? first;
  final DateTime? last;
  final String hint;
  final bool enabled;
  final bool showLabel;
  final String? error;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ExField(
      label: label,
      text: value == null ? null : dayTimeWords(value!),
      hint: hint,
      trailing: LucideIcons.calendarClock,
      enabled: enabled,
      showLabel: showLabel,
      error: error,
      onTap: (box) async {
        final d = await pickDateTime(box, initial: value, first: first ?? DateTime(now.year - 10), last: last ?? DateTime(now.year + 10), title: label);
        if (d != null) onChanged(d);
      },
    );
  }
}

/// A field that shows a span of days and opens the range calendar.
class ExDateRangeField extends StatelessWidget {
  const ExDateRangeField({super.key, required this.label, required this.value, required this.onChanged, required this.first, required this.last, this.hint = 'Any dates', this.enabled = true, this.showLabel = true});
  final String label;
  final DateTimeRange? value;
  final ValueChanged<DateTimeRange> onChanged;
  final DateTime first;
  final DateTime last;
  final String hint;
  final bool enabled;
  final bool showLabel;
  @override
  Widget build(BuildContext context) => ExField(
    label: label,
    text: value == null ? null : '${dayWords(value!.start)} to ${dayWords(value!.end)}',
    hint: hint,
    trailing: LucideIcons.calendarRange,
    enabled: enabled,
    showLabel: showLabel,
    onTap: (box) async {
      final r = await pickDateRange(box, initial: value, first: first, last: last, title: label);
      if (r != null) onChanged(r);
    },
  );
}
