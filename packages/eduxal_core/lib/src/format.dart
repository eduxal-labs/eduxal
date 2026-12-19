// Formatting of numbers, dates and money, and helpers for status labels.

import 'dart:ui' show Color;

import 'package:intl/intl.dart';

import 'theme.dart';

final _num = NumberFormat.decimalPattern();
final _day = DateFormat('d MMM y');
final _dayTime = DateFormat('d MMM y, HH:mm');
final _time = DateFormat('HH:mm');
final _monthYear = DateFormat('MMM y');

String n(num v) => _num.format(v);

DateTime? _dt(int? ms) => ms == null || ms == 0 ? null : DateTime.fromMillisecondsSinceEpoch(ms);
String date(int? ms) => _dt(ms) == null ? '—' : _day.format(_dt(ms)!);
String dateTime(int? ms) => _dt(ms) == null ? '—' : _dayTime.format(_dt(ms)!);
String time(int? ms) => _dt(ms) == null ? '—' : _time.format(_dt(ms)!);

/// "3 min ago", "in 2 days", or a date past a month.
String ago(int? ms) {
  if (ms == null || ms == 0) return '—';
  final s = ((ms - DateTime.now().millisecondsSinceEpoch) / 1000).round();
  final abs = s.abs();
  String fmt(int v, String unit) {
    final p = v == 1 ? unit : '${unit}s';
    return s < 0 ? '$v $p ago' : 'in $v $p';
  }

  if (abs < 45) return 'just now';
  if (abs < 3600) return fmt((abs / 60).round(), 'min');
  if (abs < 86400) return fmt((abs / 3600).round(), 'hour');
  if (abs < 86400 * 30) {
    final d = (abs / 86400).round();
    if (d == 1) return s < 0 ? 'yesterday' : 'tomorrow';
    return fmt(d, 'day');
  }
  return date(ms);
}

String initials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final upper = words.where((w) => w[0].toUpperCase() == w[0] && w[0].toLowerCase() != w[0]).toList();
  final pick = (upper.isNotEmpty ? upper : words).take(2).map((w) => w[0].toUpperCase()).join();
  return pick.isEmpty ? '?' : pick;
}

int hashIndex(String s, int mod) {
  var h = 0;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0xFFFFFFFF;
  }
  return h % mod;
}

String plural(num x, String one, [String? many]) => '${n(x)} ${x == 1 ? one : (many ?? '${one}s')}';

/// Integer cents in a currency, e.g. 150000 KES -> "KES 1,500.00".
String money(int cents, String currency) => '$currency ${NumberFormat('#,##0.00').format(cents / 100)}';

/// "12.50" typed by a person -> 1250 cents; null when it is not a number.
int? toCents(String s) {
  final v = double.tryParse(s.replaceAll(RegExp(r'[,\s]'), ''));
  return v == null || !v.isFinite ? null : (v * 100).round();
}

/// "2027-01" -> "Jan 2027".
String monthName(String m) {
  final p = m.split('-');
  if (p.length < 2) return m;
  return _monthYear.format(DateTime(int.parse(p[0]), int.parse(p[1])));
}

String monthKey([DateTime? d]) {
  final x = d ?? DateTime.now();
  return '${x.year}-${x.month.toString().padLeft(2, '0')}';
}

String periodName(int months) => months == 1
    ? 'month'
    : months == 3
    ? 'term'
    : months == 12
    ? 'year'
    : '$months months';

// ---------- status labels ----------

/// Tone of a chip: ok (teal), wait (amber), bad (red), info (ink), off (grey).
enum Tone { ok, wait, bad, info, off }

extension ToneColors on Tone {
  Color get bg => switch (this) {
    Tone.ok => Ex.tealSoft,
    Tone.wait => Ex.amberSoft,
    Tone.bad => Ex.redSoft,
    Tone.info => Ex.infoSoft,
    Tone.off => Ex.paper3,
  };
  Color get fg => switch (this) {
    Tone.ok => Ex.tealInk,
    Tone.wait => Ex.amberInk,
    Tone.bad => Ex.redInk,
    Tone.info => Ex.ink2,
    Tone.off => Ex.muted,
  };
}

typedef Label = (String, Tone);

/// The label for a status number, falling back to the number itself.
Label label(Map<int, Label> map, int? v) => map[v] ?? ('${v ?? '—'}', Tone.off);
