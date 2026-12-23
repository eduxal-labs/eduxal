// Weekly times on people's own clocks. The school stores a day, minutes from midnight and the time
// zone they were given in (`hours`); every screen shows them on this device's clock.

import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

const weekMinutes = 7 * 1440;

/// This device's time zone, e.g. Africa/Nairobi.
String myZone = 'UTC';

/// Reads the device's zone; safe to call again (people travel).
Future<void> loadZone() async {
  _load();
  try {
    final z = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.getLocation(z);
    myZone = z;
  } catch (_) {
    // a zone this list does not know: one with the same clock now, so times still read right
    final now = DateTime.now();
    for (final l in tz.timeZoneDatabase.locations.values) {
      if (l.name.contains('/') && l.timeZone(now.millisecondsSinceEpoch).offset.inMinutes == now.timeZoneOffset.inMinutes) {
        myZone = l.name;
        break;
      }
    }
  }
}

var _loaded = false;
void _load() {
  if (!_loaded) data.initializeTimeZones();
  _loaded = true;
}

/// Minutes a zone is ahead of UTC now.
int offsetOf(String zone, [int? at]) {
  _load();
  try {
    return tz.getLocation(zone).timeZone(at ?? DateTime.now().millisecondsSinceEpoch).offset.inMinutes;
  } catch (_) {
    return 0;
  }
}

/// A stretch of one day of the week: day 1 (Monday) to 7, minutes from midnight; `ends` up to 1440.
class Span {
  const Span(this.day, this.starts, this.ends);
  final int day;
  final int starts;
  final int ends;

  @override
  bool operator ==(Object other) => other is Span && other.day == day && other.starts == starts && other.ends == ends;
  @override
  int get hashCode => Object.hash(day, starts, ends);
  @override
  String toString() => '$day $starts-$ends';
}

/// Spans in order, with overlapping and touching ones of a day joined.
List<Span> tidy(Iterable<Span> spans) {
  final list = [...spans.where((s) => s.ends > s.starts)]..sort((a, b) => a.day != b.day ? a.day - b.day : a.starts - b.starts);
  final out = <Span>[];
  for (final s in list) {
    final last = out.lastOrNull;
    if (last != null && last.day == s.day && s.starts <= last.ends) {
      out[out.length - 1] = Span(s.day, last.starts, s.ends > last.ends ? s.ends : last.ends);
    } else {
      out.add(s);
    }
  }
  return out;
}

/// `spans` without `gone`.
List<Span> without(Iterable<Span> spans, Span gone) => tidy([
  for (final s in spans)
    if (s.day != gone.day || s.ends <= gone.starts || s.starts >= gone.ends) s else ...[Span(s.day, s.starts, gone.starts), Span(s.day, gone.ends, s.ends)],
]);

/// Rows of `hours`, on this device's clock.
List<Span> onMyClock(List<Map<String, Object?>> rows, {String? zone, int? at}) {
  final out = <Span>[];
  for (final r in rows) {
    final shift = offsetOf(zone ?? myZone, at) - offsetOf(r['zone'] as String, at);
    final starts = r['starts'] as int, length = (r['ends'] as int) - starts;
    final from = (((r['day'] as int) - 1) * 1440 + starts + shift + weekMinutes) % weekMinutes;
    final day = from ~/ 1440, end = from % 1440 + length;
    out.add(Span(day + 1, from % 1440, end > 1440 ? 1440 : end));
    if (end > 1440) out.add(Span((day + 1) % 7 + 1, 0, end - 1440));
  }
  return tidy(out);
}

String hm(int minutes) => minutes == 1440 ? '24:00' : '${'${minutes ~/ 60}'.padLeft(2, '0')}:${'${minutes % 60}'.padLeft(2, '0')}';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Mon to Fri 18:00–21:00 · Sat 09:00–12:00", days with the same times together.
String spansWords(List<Span> spans) {
  final byTimes = <String, List<int>>{};
  for (var d = 1; d <= 7; d++) {
    final t = [for (final s in spans) if (s.day == d) '${hm(s.starts)}–${hm(s.ends)}'].join(', ');
    if (t.isNotEmpty) (byTimes[t] ??= []).add(d);
  }
  return [for (final e in byTimes.entries) '${_dayWords(e.value)} ${e.key}'].join(' · ');
}

String _dayWords(List<int> days) {
  if (days.length == 7) return 'Every day';
  if (days.length > 2 && days.last - days.first == days.length - 1) return '${_days[days.first - 1]} to ${_days[days.last - 1]}';
  return days.map((d) => _days[d - 1]).join(', ');
}

/// "Mon, Wed 18:00" for lesson times.
String lessonWords(List<Span> spans) {
  final byStart = <int, List<int>>{};
  for (final s in spans) {
    // the part after midnight belongs to the lesson of the day before
    if (s.starts == 0 && spans.any((p) => p.ends == 1440 && p.day == (s.day + 5) % 7 + 1)) continue;
    (byStart[s.starts] ??= []).add(s.day);
  }
  return [for (final e in byStart.entries) '${_dayWords(e.value)} ${hm(e.key)}'].join(', ');
}
