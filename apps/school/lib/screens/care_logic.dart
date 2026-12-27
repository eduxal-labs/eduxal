// Stage 4b rules the screens share, kept free of widgets so they can be tested alone: shares in whole
// cents, allergy matching, who may see what of a visit, repeated offences and report periods.

/// Split `cost` cents over `n` students in whole cents that add up exactly; the first ones carry the extra cents.
List<int> evenShares(int cost, int n) {
  if (n <= 0) return const [];
  final base = cost ~/ n, extra = cost - base * n;
  return [for (var i = 0; i < n; i++) base + (i < extra ? 1 : 0)];
}

/// Why shares cannot be saved, or null when they can.
String? sharesProblem(int cost, List<int> shares) {
  if (shares.isEmpty) return null;
  if (shares.any((s) => s <= 0)) return 'Each share must be more than zero.';
  final sum = shares.fold<int>(0, (t, s) => t + s);
  if (sum != cost) return 'The shares must add up to the cost. They are ${sum > cost ? 'over' : 'short'} by ${(sum - cost).abs()} cents.';
  return null;
}

/// The allergy on record (condition kind 0) that matches a medicine's name, if any.
Map<String, Object?>? allergyFor(Iterable<Map<String, Object?>> conditions, String medicine) {
  final m = medicine.trim().toLowerCase();
  if (m.isEmpty) return null;
  for (final c in conditions) {
    if (c['kind'] != 0) continue;
    final n = '${c['name'] ?? ''}'.trim().toLowerCase();
    if (n.length >= 3 && (m.contains(n) || n.contains(m))) return c;
  }
  return null;
}

/// What someone who may not see health details learns of a visit: only that a student is resting or away.
String? statusOnly(Map<String, Object?> visit) => switch (visit['outcome']) {
  3 => 'Resting in the sick bay',
  1 => 'Sent home',
  2 => 'Away, at hospital',
  _ => null,
};

/// Does this visit row carry its details (the complaint) or only its status?
bool hasDetails(Map<String, Object?> visit) => visit['complaint'] != null;

/// A student's part in a case.
const parts = ['Did it', 'Was hurt', 'Saw it'];
const categories = ['Misconduct', 'Bullying', 'Absenteeism', 'Damage to property', 'Other'];
const severities = ['Minor', 'Moderate', 'Serious', 'Severe'];
const contactKinds = ['Call', 'Message', 'Visit', 'Letter'];
const damageKinds = ['Lab equipment', 'Library copy', 'Boarding item', 'Stock item', 'Other item'];

/// Students with more than one case as the one who did it, most first: `rows` are incidents (student, part, name).
List<(String, String, int)> repeatOffences(Iterable<Map<String, Object?>> rows, {int min = 2}) {
  final count = <String, int>{}, names = <String, String>{};
  for (final r in rows) {
    if (r['part'] != null && r['part'] != 0) continue;
    final id = '${r['student']}';
    count[id] = (count[id] ?? 0) + 1;
    names[id] = '${r['sname'] ?? ''}';
  }
  final out = [for (final e in count.entries) if (e.value >= min) (e.key, names[e.key]!, e.value)];
  out.sort((a, b) => b.$3 != a.$3 ? b.$3.compareTo(a.$3) : a.$2.compareTo(b.$2));
  return out;
}

enum Period { week, month, term, year }

/// A label for the period a time falls in: week = the Monday it starts, month = 2027-03, year = 2027.
/// Terms are given as (name, starts, ends) rows.
String periodLabel(int ms, Period p, [Iterable<(String, int, int)> terms = const []]) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  String two(int n) => n.toString().padLeft(2, '0');
  switch (p) {
    case Period.year:
      return '${d.year}';
    case Period.month:
      return '${d.year}-${two(d.month)}';
    case Period.week:
      final monday = DateTime.utc(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
      return 'Week of ${monday.year}-${two(monday.month)}-${two(monday.day)}';
    case Period.term:
      for (final t in terms) {
        if (ms >= t.$2 && ms <= t.$3) return t.$1;
      }
      return 'Outside a term';
  }
}

/// Count and total by period label, newest label first: `rows` give a time, an optional reason and a cost.
Map<String, (int, int)> byPeriod(Iterable<(int, int)> rows, Period p, [Iterable<(String, int, int)> terms = const []]) {
  final out = <String, (int, int)>{};
  for (final r in rows) {
    final k = periodLabel(r.$1, p, terms), old = out[k] ?? (0, 0);
    out[k] = (old.$1 + 1, old.$2 + r.$2);
  }
  final keys = out.keys.toList()..sort((a, b) => b.compareTo(a));
  return {for (final k in keys) k: out[k]!};
}

/// Visits grouped by what they were for (the first words of the complaint, lower-cased), most common first.
List<(String, int)> visitsByReason(Iterable<String> complaints) {
  final count = <String, int>{};
  for (final c in complaints) {
    final k = c.trim().toLowerCase().split(RegExp(r'[,.;:]')).first.trim();
    if (k.isNotEmpty) count[k] = (count[k] ?? 0) + 1;
  }
  final out = [for (final e in count.entries) (e.key, e.value)];
  out.sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  return out;
}

/// What the school said no to, in plain words (added to the app's own list of refusals).
const careReasons = {
  'allergy': 'This student has an allergy on record that matches this medicine. Give it only with a reason.',
  'self_approval': 'Someone else must approve a charge you reported.',
  'shares_uneven': 'The shares must add up exactly to the cost.',
  'shares_invalid': 'Check the shares: each one needs a whole number of cents above zero, once per student.',
  'amount_too_large': 'That is more than this student still owes.',
  'already_paid': 'The guardian has already paid this part. Refund it in finance first.',
  'reason_required': 'Say why.',
  'charge_closed': 'This charge was cancelled.',
  'case_closed': 'This case is closed.',
  'no_decision': 'Record the decision before closing.',
  'no_punishment': 'Decide the action first.',
  'no_appeal': 'There is no open appeal.',
  'waiting_stock': 'The shared stock is not connected to this school yet.',
  'waiting_registers': 'The equipment and library records are not connected to this school yet.',
  'waiting_finance': 'Purchases are not connected to this school yet.',
  'not_enough': 'There is not enough in stock.',
  'expired': 'Only expired stock is left.',
  'level_in_use': 'A punishment already uses this level.',
};

/// Cents from what someone typed ("12.50", "1,200"), or null when it is not an amount above zero.
int? parseCents(String text) {
  final t = text.replaceAll(',', '').trim();
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(t)) return null;
  final parts = t.split('.');
  final c = int.parse(parts[0]) * 100 + (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
  return c > 0 ? c : null;
}

/// Medicine the dispensary can give: id, name, how many are left. It comes from the shared stock records
/// of the stock stage; until those are in this app it is empty, and the screens say so.
/// WAITING: connect to the stock tables when claude/stage-4a-records is merged.
List<({List<int> id, String name, int left})> medicineChoices(Object? db) => const [];
