// Records (stock, equipment, library, boarding, kitchen, laboratories): what the screens read from the device's
// tables and the sums they show. Pure where it can be, so the tests need no school.

import '../data/db.dart';
import '../data/ids.dart';

const day = 86400000;

const storeKinds = ['General', 'Kitchen', 'Library', 'Lab', 'Dispensary', 'Boarding'];
const moveWords = ['Received', 'Issued', 'Used', 'Returned', 'Moved', 'Damaged', 'Lost', 'Expired', 'Counted'];
const mealNames = ['Breakfast', 'Lunch', 'Supper', 'Tea'];
const houseGenders = ['Mixed', 'Boys', 'Girls'];
const assetStates = ['In use', 'In repair', 'Damaged', 'Lost', 'Written off'];
const conditions = ['New', 'Good', 'Fair', 'Poor'];
const copyStates = ['In', 'Out', 'Lost', 'Damaged'];
const loanStates = ['Out', 'Returned', 'Lost', 'Damaged'];
/// Movements that took stock out: what counts as usage.
const outKinds = [1, 2, 5, 6, 7];

/// Boarding is on: one row, off until the school switches it on.
bool boardingOn(Db db) => (db.value('SELECT boarding FROM keeping LIMIT 1') as int?) == 1;

({int max, int days}) loanLimits(Db db) {
  final r = db.first('SELECT loanmax, loandays FROM keeping LIMIT 1');
  return (max: (r?['loanmax'] as int?) ?? 3, days: (r?['loandays'] as int?) ?? 14);
}

/// Start of the UTC day.
int dayStart(int ms) => ms - (ms % day);

class Total {
  Total(this.key, this.qty, this.cost);
  final String key;
  int qty;
  int cost;
}

/// Usage and cost by 'day', 'week' (Monday), 'month', 'term' or 'year'. Only what went out counts.
List<Total> totals(List<Map<String, Object?>> moves, String by, [List<Map<String, Object?>> terms = const [], List<int> kinds = outKinds]) {
  final out = <String, Total>{};
  String iso(int t) => DateTime.fromMillisecondsSinceEpoch(t, isUtc: true).toIso8601String();
  for (final m in moves) {
    final kind = m['kind'] as int, time = m['time'] as int;
    if (!kinds.contains(kind)) continue;
    final d = DateTime.fromMillisecondsSinceEpoch(time, isUtc: true);
    final key = switch (by) {
      'day' => iso(time).substring(0, 10),
      'week' => iso(dayStart(time) - (d.weekday - 1) * day).substring(0, 10),
      'month' => iso(time).substring(0, 7),
      'year' => '${d.year}',
      _ => () {
        for (final t in terms) {
          if (time >= (t['starts'] as int) && time <= (t['ends'] as int) + day) return '${t['year']} term ${t['number']}';
        }
        return 'no term';
      }(),
    };
    final t = out.putIfAbsent(key, () => Total(key, 0, 0));
    t.qty += -(m['delta'] as int);
    t.cost += (m['cost'] as int?) ?? 0;
  }
  return out.values.toList()..sort((a, b) => a.key.compareTo(b.key));
}

/// Loans still out and past their due date, the longest overdue first.
List<Map<String, Object?>> overdueLoans(Db db, int now) => db.select(
  '''SELECT l.*, b.title, CASE l.kind WHEN 0 THEN st.name ELSE u.name END AS who, c.code
     FROM loans l JOIN books b ON b.id = l.book LEFT JOIN copies c ON c.id = l.copy
     LEFT JOIN students st ON st.id = l.borrower AND l.kind = 0 LEFT JOIN users u ON u.id = l.borrower AND l.kind = 1
     WHERE l.state = 0 AND l.due < ? ORDER BY l.due''',
  [now],
);

/// Loans still out (not yet returned), soonest due first.
List<Map<String, Object?>> openLoans(Db db) => db.select(
  '''SELECT l.*, b.title, CASE l.kind WHEN 0 THEN st.name ELSE u.name END AS who, c.code
     FROM loans l JOIN books b ON b.id = l.book LEFT JOIN copies c ON c.id = l.copy
     LEFT JOIN students st ON st.id = l.borrower AND l.kind = 0 LEFT JOIN users u ON u.id = l.borrower AND l.kind = 1
     WHERE l.state = 0 ORDER BY l.due''',
);

int occupants(Db db, Object? cube) => db.count('SELECT count(*) FROM beds WHERE cube = ? AND "left" IS NULL', [cube]);

/// Items at or under their low-stock level.
int lowCount(Db db) => db.count('SELECT count(*) FROM stock WHERE archived = 0 AND balance <= low AND low > 0');

String dayLabel(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]}';
}

String qtyText(int qty, String unit) => '$qty $unit';

/// A reference to a thing the records keep (an item, an asset or a book copy), so other areas, such as discipline, can link to it.
class RecordRef {
  const RecordRef(this.kind, this.id);
  static const item = 0, asset = 1, copy = 2;
  final int kind;
  final String id;

  /// What it is called, or null when this device has no such thing.
  String? name(Db db) {
    final key = bytesOf(id);
    switch (kind) {
      case item:
        return db.first('SELECT name FROM stock WHERE id = ?', [key])?['name'] as String?;
      case asset:
        final a = db.first('SELECT name, tag FROM assets WHERE id = ?', [key]);
        return a == null ? null : '${a['name']} ${a['tag']}';
      case copy:
        final c = db.first('SELECT c.code, b.title FROM copies c JOIN books b ON b.id = c.book WHERE c.id = ?', [key]);
        return c == null ? null : '${c['title']} ${c['code']}';
    }
    return null;
  }
}

// ---- what each page of records counts ----

const kindGeneral = 0, kindKitchen = 1, kindLibrary = 2, kindLab = 3, kindDispensary = 4, kindBoarding = 5;

String _in(List<int> kinds) => kinds.isEmpty ? 'NULL' : kinds.join(', ');

/// Items (not archived) held in stores of these kinds, or in one store.
List<Map<String, Object?>> stockOf(Db db, List<int> kinds, {Object? store}) => db.select(
  'SELECT i.*, st.name AS sname, st.kind AS skind FROM stock i JOIN stores st ON st.id = i.store '
  'WHERE i.archived = 0 AND ${store == null ? 'st.kind IN (${_in(kinds)})' : 'i.store = ?'} ORDER BY st.name, i.name',
  [?store],
);

/// Items at or under their low-stock level, among stores of these kinds.
int lowIn(Db db, List<int> kinds) => db.count('SELECT count(*) FROM stock i JOIN stores st ON st.id = i.store WHERE i.archived = 0 AND i.low > 0 AND i.balance <= i.low AND st.kind IN (${_in(kinds)})');

/// Items with a batch that expires within `days` (or already has), among stores of these kinds.
int expiringIn(Db db, List<int> kinds, int now, {int days = 30}) => db.count(
  'SELECT count(DISTINCT i.id) FROM stock i JOIN stores st ON st.id = i.store JOIN batches b ON b.item = i.id '
  'WHERE i.archived = 0 AND b.qty > 0 AND b.expiry IS NOT NULL AND b.expiry < ? AND st.kind IN (${_in(kinds)})',
  [now + days * day],
);

/// Stores of these kinds.
List<Map<String, Object?>> storesOf(Db db, List<int> kinds) => db.select('SELECT * FROM stores WHERE kind IN (${_in(kinds)}) ORDER BY name');

/// Beds taken and beds in all, across every cube.
({int taken, int beds}) bedCount(Db db) => (
  taken: db.count('SELECT count(*) FROM beds WHERE "left" IS NULL'),
  beds: (db.value('SELECT coalesce(sum(capacity), 0) FROM cubes') as int?) ?? 0,
);

/// The roll of today: the latest round called today, with who was missing; null when none was called.
({int round, int present, int missing})? rollToday(Db db, int now) {
  final today = dayStart(now);
  final r = db.value('SELECT max(round) FROM rolls WHERE day = ?', [today]) as int?;
  if (r == null) return null;
  final present = db.count('SELECT count(*) FROM rolls WHERE day = ? AND round = ? AND present = 1', [today, r]);
  final missing = db.count('SELECT count(*) FROM rolls WHERE day = ? AND round = ? AND present = 0', [today, r]);
  return (round: r, present: present, missing: missing);
}
