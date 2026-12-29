// A start and an end time chosen on wheels, side by side: hours and minutes turn, a tap on a number goes to it, and the usual
// lengths are one tap. Moving the start keeps the length. Times are minutes from midnight.

import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The value of a times field, "480-520"; null when it holds none.
({int start, int end})? readTimes(Object? v) {
  final m = RegExp(r'^(\d+)-(\d+)$').firstMatch('${v ?? ''}');
  return m == null ? null : (start: int.parse(m.group(1)!), end: int.parse(m.group(2)!));
}

String writeTimes(int start, int end) => '$start-$end';

String _two(int n) => n.toString().padLeft(2, '0');

class TimeRangeInput extends StatefulWidget {
  const TimeRangeInput({super.key, required this.start, required this.end, required this.onChanged, this.error, this.lengths = const [10, 15, 20, 30, 35, 40, 45, 60]});
  final int start;
  final int end;
  final void Function(int start, int end) onChanged;
  final String? error;

  /// The lengths offered under the wheels, in minutes.
  final List<int> lengths;
  @override
  State<TimeRangeInput> createState() => _TimeRangeInputState();
}

class _TimeRangeInputState extends State<TimeRangeInput> {
  static const _last = 24 * 60 - 1;
  late int _start = widget.start, _end = widget.end;

  /// Kept while the start turns, also past the end of the day and back.
  late int _length = _end > _start ? _end - _start : 40;
  final _startKey = GlobalKey<_ClockState>(), _endKey = GlobalKey<_ClockState>();

  void _tell() => widget.onChanged(_start, _end);

  void _setStart(int v) {
    if (v == _start) return;
    setState(() {
      _start = v;
      _end = (v + _length).clamp(0, _last);
    });
    _endKey.currentState?.show(_end);
    _tell();
  }

  void _setEnd(int v) {
    if (v == _end) return;
    setState(() {
      _end = v;
      if (v > _start) _length = v - _start;
    });
    _tell();
  }

  void _setLength(int n) {
    setState(() {
      _length = n;
      _end = (_start + n).clamp(0, _last);
    });
    _endKey.currentState?.show(_end);
    _tell();
  }

  @override
  Widget build(BuildContext context) {
    final n = _end - _start;
    final wrong = widget.error != null || n <= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          decoration: BoxDecoration(
            color: Ex.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: wrong ? Ex.redInk : Ex.line),
          ),
          child: Row(
            children: [
              Expanded(child: _Clock(key: _startKey, label: 'Start', value: _start, onChanged: _setStart)),
              Container(width: 1, height: 96, margin: const EdgeInsets.symmetric(horizontal: 10), color: Ex.line),
              Expanded(child: _Clock(key: _endKey, label: 'End', value: _end, onChanged: _setEnd)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final m in widget.lengths)
              Semantics(
                button: true,
                selected: n == m,
                child: Material(
                  color: n == m ? Ex.ink : Ex.white,
                  shape: StadiumBorder(side: BorderSide(color: n == m ? Ex.ink : Ex.line)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('length-$m'),
                    onTap: () => _setLength(m),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: Text('$m min', style: Ex.text(size: 13, color: n == m ? Colors.white : Ex.ink)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          wrong ? 'It must end after it starts.' : '${_two(_start ~/ 60)}:${_two(_start % 60)} to ${_two(_end ~/ 60)}:${_two(_end % 60)} · $n minutes',
          style: Ex.text(size: 13, color: wrong ? Ex.redInk : Ex.muted),
        ),
      ],
    );
  }
}

/// One time on wheels (the start of a school day): hours and minutes turn, a tap on a number goes to it. [label] names the wheels
/// for screen readers and keys them ('Start-hour', 'Start-minute'); the time is shown under them as 08:00. Minutes from midnight.
class TimeInput extends StatefulWidget {
  const TimeInput({super.key, required this.value, required this.onChanged, this.label = 'Start'});
  final int value;
  final ValueChanged<int> onChanged;
  final String label;
  @override
  State<TimeInput> createState() => _TimeInputState();
}

class _TimeInputState extends State<TimeInput> {
  final _key = GlobalKey<_ClockState>();

  @override
  void didUpdateWidget(TimeInput old) {
    super.didUpdateWidget(old);
    // another day, or the time set elsewhere: the wheels turn to it without reporting a change
    if (old.value != widget.value) _key.currentState?.show(widget.value);
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
    decoration: BoxDecoration(color: Ex.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Ex.line)),
    child: _Clock(key: _key, label: widget.label, value: widget.value, onChanged: widget.onChanged),
  );
}

/// One time: an hour wheel and a minute wheel.
class _Clock extends StatefulWidget {
  const _Clock({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late int _v = widget.value;
  late final _hour = FixedExtentScrollController(initialItem: _v ~/ 60), _minute = FixedExtentScrollController(initialItem: _v % 60);

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  /// Turns the wheels to a time set elsewhere. The value is set first, so the wheels report nothing new.
  void show(int v) {
    _v = v;
    _turn(_hour, v ~/ 60, 24);
    _turn(_minute, v % 60, 60);
  }

  /// The nearest way round to [to] on a wheel of [count].
  static int _near(int at, int to, int count) {
    var by = (to - at) % count;
    if (by > count ~/ 2) by -= count;
    return at + by;
  }

  void _turn(FixedExtentScrollController c, int to, int count) {
    if (!c.hasClients) return;
    final item = _near(c.selectedItem, to, count);
    if (item != c.selectedItem) c.jumpToItem(item);
  }

  void _set(int v) {
    if (v == _v) return;
    _v = v;
    widget.onChanged(v);
  }

  Widget _wheel(FixedExtentScrollController c, int count, int at, String unit, ValueChanged<int> onChanged) => Expanded(
    child: Semantics(
      label: '${widget.label} $unit',
      value: _two(at),
      increasedValue: _two((at + 1) % count),
      decreasedValue: _two((at - 1) % count),
      onIncrease: () => c.jumpToItem(c.selectedItem + 1),
      onDecrease: () => c.jumpToItem(c.selectedItem - 1),
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('${widget.label}-$unit'),
          height: 108,
          alignment: Alignment.center,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The band the chosen number sits in.
              Container(
                height: 36,
                decoration: BoxDecoration(color: Ex.paper3, borderRadius: BorderRadius.circular(8)),
              ),
              // A mouse can drag it too.
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false, dragDevices: PointerDeviceKind.values.toSet()),
                child: ListWheelScrollView.useDelegate(
                  controller: c,
                  itemExtent: 36,
                  diameterRatio: 1.5,
                  perspective: 0.003,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: onChanged,
                  childDelegate: ListWheelChildLoopingListDelegate(
                    children: [
                      for (var i = 0; i < count; i++)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => c.animateToItem(_near(c.selectedItem, i, count), duration: const Duration(milliseconds: 180), curve: Curves.easeOut),
                          child: Center(
                            child: Text(
                              _two(i),
                              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                              style: Ex.text(size: 20, weight: i == at ? FontWeight.w600 : FontWeight.w400, color: i == at ? Ex.ink : Ex.faint),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(widget.label, style: Ex.text(size: 13, color: Ex.muted)),
      const SizedBox(height: 4),
      Row(
        children: [
          _wheel(_hour, 24, widget.value ~/ 60, 'hour', (i) => _set(i * 60 + _v % 60)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Text(':', style: Ex.text(size: 20, color: Ex.muted)),
          ),
          _wheel(_minute, 60, widget.value % 60, 'minute', (i) => _set(_v ~/ 60 * 60 + i)),
        ],
      ),
    ],
  );
}
