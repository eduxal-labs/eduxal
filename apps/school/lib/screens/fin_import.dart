// Reading a bank statement out of a file (CSV or Excel, through TableFile): the person says which column is the date, the description, the amounts and
// the reference, and these functions turn the rows into statement lines in whole cents. They are strict about what they cannot read: a row that is not a
// date and an amount is left out and counted, never guessed at. Pure Dart, so it is tested without a screen.

import '../data/table_file.dart';

/// What a column of the file holds.
enum StatementField { date, text, amount, money_in, money_out, reference }

/// One line of a statement: a day (midnight UTC, ms), words, whole cents (money in positive, money out negative) and a reference.
class StatementLine {
  const StatementLine(this.day, this.text, this.cents, this.reference);
  final int day;
  final String text;
  final int cents;
  final String? reference;
}

class StatementRead {
  const StatementRead(this.lines, this.skipped, this.why);
  final List<StatementLine> lines;

  /// Rows that were not read, with the line of the file and why.
  final int skipped;
  final List<String> why;
}

const _months = {'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, 'jul': 7, 'aug': 8, 'sep': 9, 'sept': 9, 'oct': 10, 'nov': 11, 'dec': 12, 'january': 1, 'february': 2, 'march': 3, 'april': 4, 'june': 6, 'july': 7, 'august': 8, 'september': 9, 'october': 10, 'november': 11, 'december': 12};

/// A date as written in bank files: 2026-03-14, 14/03/2026, 14-03-26, 14 Mar 2026, 14-Mar-2026, 14.03.2026, or an Excel day number. Day-first unless the
/// first number cannot be a day (then month-first). Null when it is not a date.
int? readDate(String raw, {bool monthFirst = false}) {
  final t = raw.trim();
  if (t.isEmpty) return null;
  int? make(int y, int m, int d) {
    if (y < 100) y += 2000;
    if (y < 1990 || y > 2100 || m < 1 || m > 12 || d < 1 || d > 31) return null;
    final v = DateTime.utc(y, m, d);
    return v.month == m ? v.millisecondsSinceEpoch : null;
  }

  var m = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})').firstMatch(t);
  if (m != null) return make(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  m = RegExp(r'^(\d{1,2})[-/. ]([A-Za-z]{3,9})[-/. ,]*(\d{2,4})').firstMatch(t);
  if (m != null) {
    final mo = _months[m.group(2)!.toLowerCase()];
    return mo == null ? null : make(int.parse(m.group(3)!), mo, int.parse(m.group(1)!));
  }
  m = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{2,4})').firstMatch(t);
  if (m != null) {
    var a = int.parse(m.group(1)!), b = int.parse(m.group(2)!);
    if (monthFirst || (a <= 12 && b > 12)) (a, b) = (b, a);
    return make(int.parse(m.group(3)!), b, a);
  }
  // An Excel date is a number of days from 30 December 1899.
  final n = double.tryParse(t);
  if (n != null && n > 30000 && n < 80000) return DateTime.utc(1899, 12, 30).add(Duration(days: n.floor())).millisecondsSinceEpoch;
  return null;
}

/// An amount in whole cents: 1,250.50 · (1,250.50) · -1250.5 · 1250.50 DR · 1 250,00 (a comma with two digits after it is a decimal comma). Null when it is not an amount.
int? readAmount(String raw) {
  var t = raw.trim().replaceAll(RegExp(r'^[A-Za-z]{3}\s*(?=[\d(-])'), '').replaceAll('\u00a0', ' ');
  if (t.isEmpty) return null;
  var negative = false;
  if (t.startsWith('(') && t.endsWith(')')) (negative = true, t = t.substring(1, t.length - 1));
  final suffix = RegExp(r'\s*(DR|CR|Dr|Cr)\.?$').firstMatch(t);
  if (suffix != null) {
    if (suffix.group(1)!.toUpperCase() == 'DR') negative = true;
    t = t.substring(0, suffix.start);
  }
  if (t.startsWith('-') || t.startsWith('−')) (negative = !negative, t = t.substring(1));
  if (t.startsWith('+')) t = t.substring(1);
  t = t.replaceAll(' ', '');
  // A decimal comma ("1250,50", "1.250,50") when the last separator is a comma followed by one or two digits.
  final comma = RegExp(r',(\d{1,2})$').firstMatch(t);
  if (comma != null && !t.contains(RegExp(r'\.\d{1,2}$'))) {
    t = '${t.substring(0, comma.start).replaceAll('.', '').replaceAll(',', '')}.${comma.group(1)}';
  } else {
    t = t.replaceAll(',', '');
  }
  final m = RegExp(r'^(\d{1,13})(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  final cents = int.parse(m.group(1)!) * 100 + (m.group(2) == null ? 0 : int.parse(m.group(2)!.padRight(2, '0')));
  if (cents > 1000000000000) return null;
  return negative ? -cents : cents;
}

/// Which column probably holds what, from the headings and the first rows.
Map<StatementField, int> guessColumns(TableFile t) {
  final out = <StatementField, int>{};
  final cols = t.columns.map((c) => c.toLowerCase()).toList();
  int? find(List<String> words, {bool exact = false}) {
    for (var i = 0; i < cols.length; i++) {
      if (out.containsValue(i)) continue;
      // Short codes (cr, dr) must be a word of their own: "description" has "cr" in it.
      if (words.any((w) => exact ? cols[i] == w : (w.length <= 2 ? RegExp('(^|[^a-z])$w([^a-z]|\$)').hasMatch(cols[i]) : cols[i].contains(w)))) return i;
    }
    return null;
  }

  void put(StatementField f, int? i) => i == null ? null : out[f] = i;
  put(StatementField.date, find(['date', 'day', 'posted', 'value date', 'trans']));
  put(StatementField.money_in, find(['credit', 'deposit', 'paid in', 'money in', 'receipt', 'cr']));
  put(StatementField.money_out, find(['debit', 'withdraw', 'paid out', 'money out', 'dr']));
  if (!out.containsKey(StatementField.money_in) || !out.containsKey(StatementField.money_out)) {
    out.remove(StatementField.money_in);
    out.remove(StatementField.money_out);
    put(StatementField.amount, find(['amount', 'value', 'sum']));
  }
  put(StatementField.reference, find(['ref', 'receipt no', 'transaction id', 'cheque', 'code']));
  put(StatementField.text, find(['description', 'details', 'narrat', 'particulars', 'text', 'name', 'memo']));
  // Fall back on looking at the first rows: a column of dates, a column of amounts.
  for (var i = 0; i < t.width; i++) {
    if (out.containsValue(i)) continue;
    final sample = t.rows.take(5).map((r) => r[i]).where((v) => v.trim().isNotEmpty).toList();
    if (sample.isEmpty) continue;
    if (!out.containsKey(StatementField.date) && sample.every((v) => readDate(v) != null)) {
      out[StatementField.date] = i;
    } else if (!out.containsKey(StatementField.amount) && !out.containsKey(StatementField.money_in) && sample.every((v) => readAmount(v) != null)) {
      out[StatementField.amount] = i;
    } else if (!out.containsKey(StatementField.text)) {
      out[StatementField.text] = i;
    }
  }
  return out;
}

/// The lines of a statement from a file and the columns chosen. A row that has no readable date or amount is skipped (and counted).
StatementRead readStatement(TableFile t, Map<StatementField, int> from, {bool monthFirst = false}) {
  final lines = <StatementLine>[];
  final why = <String>[];
  var skipped = 0;
  String cell(List<String> r, StatementField f) {
    final i = from[f];
    return i == null || i >= r.length ? '' : r[i].trim();
  }

  for (var n = 0; n < t.rows.length; n++) {
    final r = t.rows[n];
    if (r.every((c) => c.trim().isEmpty)) continue;
    final day = readDate(cell(r, StatementField.date), monthFirst: monthFirst);
    int? cents;
    if (from.containsKey(StatementField.amount)) {
      cents = readAmount(cell(r, StatementField.amount));
    } else {
      final i = readAmount(cell(r, StatementField.money_in)), o = readAmount(cell(r, StatementField.money_out));
      if (i != null && i != 0 && (o == null || o == 0)) {
        cents = i.abs();
      } else if (o != null && o != 0 && (i == null || i == 0)) {
        cents = -o.abs();
      } else if (i != null && o != null && i != 0 && o != 0) {
        cents = i.abs() - o.abs();
      }
    }
    if (day == null || cents == null || cents == 0) {
      skipped++;
      if (why.length < 5 && r.any((c) => c.trim().isNotEmpty)) why.add('Line ${t.lineOf(n)}: ${day == null ? 'no date I can read' : 'no amount I can read'}');
      continue;
    }
    final text = cell(r, StatementField.text), ref = cell(r, StatementField.reference);
    lines.add(StatementLine(day, text.isEmpty ? '(no description)' : (text.length > 200 ? text.substring(0, 200) : text), cents, ref.isEmpty ? null : (ref.length > 80 ? ref.substring(0, 80) : ref)));
  }
  return StatementRead(lines, skipped, why);
}
