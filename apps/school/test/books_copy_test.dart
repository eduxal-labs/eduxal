// The copy of the books' raw rows on the device (lib/finance/books_copy.dart) against a stand-in for the school that answers as GET books/rows does:
// pages, the mark of the first page, changes and removed rows after it, a mark ahead of the log, a refusal. No real names.
import 'package:eduxal_core/eduxal_core.dart' show ApiError;
import 'package:eduxal_school/data/db.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/finance/books_copy.dart';
import 'package:flutter_test/flutter_test.dart';

String hex(int n) => n.toRadixString(16).padLeft(24, '0');

/// The school's side: rows of the four tables, and the log of what changed.
class FakeSchool {
  final cols = {
    'journals': ['id', 'number', 'day', 'kind', 'status', 'memo', 'source', 'ref', 'reverses', 'reason', 'staff', 'approver', 'created', 'posted'],
    'jlines': ['journal', 'position', 'account', 'party', 'department', 'debit', 'credit', 'memo'],
    'recon_lines': ['id', 'recon', 'day', 'text', 'amount', 'reference', 'journal', 'position', 'status'],
    'ticks': ['journal', 'position', 'recon', 'line', 'created'],
  };
  final rows = {for (final t in BooksCopy.tables) t: <String, List<Object?>>{}};
  final log = <({int seq, String t, String key, bool removed})>[];
  final _latest = <String, int>{};
  final _sorted = <String, List<String>>{};
  var seq = 0;
  var calls = 0;
  int? breakAt;
  int? refuse;
  bool reset = false;

  String keyOf(String t, List<Object?> r) => t == 'journals' || t == 'recon_lines' ? r[0] as String : '${r[0]}:${r[1]}';

  void put(String t, List<Object?> r) {
    final k = keyOf(t, r);
    rows[t]![k] = r;
    _sorted.remove(t);
    log.add((seq: ++seq, t: t, key: k, removed: false));
    _latest['$t|$k'] = seq;
  }

  void remove(String t, String k) {
    rows[t]!.remove(k);
    _sorted.remove(t);
    log.add((seq: ++seq, t: t, key: k, removed: true));
    _latest['$t|$k'] = seq;
  }

  void journal(int n, {int lines = 2, int day = 20000}) {
    put('journals', [hex(n), n, day, 0, 1, 'Entry $n', 'payment', hex(900000 + n), null, null, null, null, 1000 + n, 1000 + n]);
    for (var i = 0; i < lines; i++) {
      put('jlines', [hex(n), i, hex(i == 0 ? 7 : 8), i == 0 ? hex(500 + n % 5) : null, null, i == 0 ? 100 * n : 0, i == 0 ? 0 : 100 * n, null]);
    }
  }

  Future<Map<String, Object?>> answer(Map<String, String> q) async {
    calls++;
    if (refuse != null) throw ApiError(refuse!, 'forbidden', 'no');
    if (breakAt != null && calls == breakAt) throw ApiError(0, 'offline', 'the connection broke');
    final t = q['table']!, since = int.parse(q['since'] ?? '0'), limit = int.parse(q['limit'] ?? '2000'), after = q['after'] ?? '';
    final head = seq;
    if (reset || since > head) return {'table': t, 'cols': cols[t], 'rows': [], 'removed': [], 'next': null, 'mark': head, 'reset': true};
    if (since == 0) {
      final keys = _sorted[t] ??= (rows[t]!.keys.toList()..sort((a, b) => _cmp(t, a, b)));
      var lo = 0, hi = keys.length;
      if (after.isNotEmpty) {
        while (lo < hi) {
          final mid = (lo + hi) ~/ 2;
          if (_cmp(t, keys[mid], after) > 0) {
            hi = mid;
          } else {
            lo = mid + 1;
          }
        }
      }
      final end = lo + limit < keys.length ? lo + limit : keys.length;
      final page = keys.sublist(lo, end);
      return {'table': t, 'cols': cols[t], 'rows': [for (final k in page) rows[t]![k]], 'removed': [], 'next': end < keys.length ? page.last : null, 'mark': head, 'reset': false};
    }
    final from = after.isEmpty ? since : int.parse(after);
    final entries = log.where((e) => e.t == t && e.seq > from && _latest['$t|${e.key}'] == e.seq).toList();
    final page = entries.take(limit).toList();
    final more = entries.length > limit;
    final last = page.isEmpty ? from : page.last.seq;
    return {
      'table': t,
      'cols': cols[t],
      'rows': [for (final e in page) if (!e.removed && rows[t]!.containsKey(e.key)) rows[t]![e.key]],
      'removed': [for (final e in page) if (e.removed || !rows[t]!.containsKey(e.key)) e.key],
      'next': more ? '$last' : null,
      'mark': more ? last : (last > head ? last : head),
      'reset': false,
    };
  }

  int _cmp(String t, String a, String b) {
    if (t == 'journals' || t == 'recon_lines') return a.compareTo(b);
    final x = a.split(':'), y = b.split(':');
    final c = x[0].compareTo(y[0]);
    return c != 0 ? c : int.parse(x[1]).compareTo(int.parse(y[1]));
  }
}

int n(Db db, String t) => db.count('SELECT count(*) FROM ${BooksCopy.name(t)}');

void main() {
  test('the first copy comes in pages, is complete only when every table has been read, and equals the school\'s rows', () async {
    final school = FakeSchool();
    for (var i = 1; i <= 25; i++) {
      school.journal(i);
    }
    school.put('recon_lines', [hex(1), hex(70), 20001, 'Deposit', 400, 'REF', null, null, 0]);
    school.put('ticks', [hex(3), 0, hex(70), hex(1), 1003]);
    final db = Db.memory();
    final copy = BooksCopy(db, school.answer, limit: 4);
    expect(BooksCopy.isComplete(db), isFalse);
    expect(BooksCopy.progress(db), 0);
    await copy.run();
    expect(BooksCopy.isComplete(db), isTrue);
    expect(BooksCopy.progress(db), 1);
    expect([for (final t in BooksCopy.tables) n(db, t)], [25, 50, 1, 1]);
    // the rows are the same, ids as blobs
    final j = db.first('SELECT * FROM bk_journals WHERE id = ?', [bytesOf(hex(7))])!;
    expect([hexOf(j['id']), j['number'], j['memo'], hexOf(j['ref'])], [hex(7), 7, 'Entry 7', hex(900007)]);
    expect(db.count('SELECT sum(debit) - sum(credit) FROM bk_jlines'), 0);
    expect(db.count('SELECT count(*) FROM bk_jlines WHERE party IS NOT NULL'), 25);
  });

  test('a download that breaks goes on from the page it stopped at, and not from the start', () async {
    final school = FakeSchool();
    for (var i = 1; i <= 30; i++) {
      school.journal(i);
    }
    final db = Db.memory();
    final copy = BooksCopy(db, school.answer, limit: 5);
    school.breakAt = 4;
    await expectLater(copy.run(), throwsA(isA<ApiError>()));
    expect(BooksCopy.isComplete(db), isFalse);
    final got = n(db, 'journals');
    expect(got, 15, reason: 'three pages of five were kept');
    school.calls = 0;
    school.breakAt = null;
    await copy.run();
    expect(BooksCopy.isComplete(db), isTrue);
    expect([n(db, 'journals'), n(db, 'jlines')], [30, 60]);
    expect(school.calls, lessThan(30), reason: 'it did not begin again: journals needed 3 more pages, the others their own');
  });

  test('changes after the copy (a new row, a changed row, a removed row) arrive, and only those', () async {
    final school = FakeSchool();
    for (var i = 1; i <= 10; i++) {
      school.journal(i);
    }
    school.put('ticks', [hex(3), 0, hex(70), hex(1), 1003]);
    school.put('recon_lines', [hex(1), hex(70), 20001, 'Deposit', 400, null, hex(3), 0, 1]);
    final db = Db.memory();
    final copy = BooksCopy(db, school.answer, limit: 4);
    await copy.run();
    // changes while the school goes on
    school.journal(11);
    school.put('journals', [hex(2), 2, 20000, 0, 1, 'Entry 2 (changed)', 'payment', hex(900002), null, null, null, null, 1002, 1002]);
    school.remove('ticks', '${hex(3)}:0');
    school.put('recon_lines', [hex(1), hex(70), 20001, 'Deposit', 400, null, null, null, 0]);
    school.calls = 0;
    await copy.run();
    expect([n(db, 'journals'), n(db, 'jlines'), n(db, 'ticks')], [11, 22, 0]);
    expect(db.first('SELECT memo FROM bk_journals WHERE id = ?', [bytesOf(hex(2))])!['memo'], 'Entry 2 (changed)');
    expect(db.first('SELECT status FROM bk_recon_lines')!['status'], 0);
    // nothing changed: one question for each table, nothing more
    school.calls = 0;
    await copy.run();
    expect(school.calls, 4);
    expect(n(db, 'journals'), 11);
  });

  test('a change that lands while the first copy is being read is not lost', () async {
    final school = FakeSchool();
    for (var i = 1; i <= 12; i++) {
      school.journal(i);
    }
    final db = Db.memory();
    var pages = 0;
    final copy = BooksCopy(db, (q) async {
      final a = await school.answer(q);
      // after the second page of journals, the school changes a row that was already sent and adds one
      if (q['table'] == 'journals' && q['since'] == '0' && ++pages == 2) {
        school.put('journals', [hex(1), 1, 20000, 0, 1, 'Entry 1 (changed)', 'payment', hex(900001), null, null, null, null, 1001, 1001]);
        school.journal(13);
      }
      return a;
    }, limit: 4);
    await copy.run();
    expect(n(db, 'journals'), 13);
    expect(n(db, 'jlines'), 26);
    expect(db.first('SELECT memo FROM bk_journals WHERE id = ?', [bytesOf(hex(1))])!['memo'], 'Entry 1 (changed)');
  });

  test('a mark ahead of the school starts again; a refusal takes the copy away', () async {
    final school = FakeSchool();
    for (var i = 1; i <= 6; i++) {
      school.journal(i);
    }
    final db = Db.memory();
    final copy = BooksCopy(db, school.answer, limit: 4);
    await copy.run();
    expect(BooksCopy.isComplete(db), isTrue);
    // the school was put back: its log is behind the device's mark, and it has other rows
    final other = FakeSchool();
    for (var i = 100; i < 103; i++) {
      other.journal(i);
    }
    await BooksCopy(db, other.answer, limit: 4).run();
    expect(BooksCopy.isComplete(db), isTrue);
    expect(n(db, 'journals'), 3, reason: 'only the rows of the school as it is now');
    expect(db.count("SELECT count(*) FROM bk_journals WHERE memo = 'Entry 3'"), 0);
    // the right is taken away
    other.refuse = 403;
    await expectLater(BooksCopy(db, other.answer).run(), throwsA(isA<ApiError>()));
    expect(db.hasTable('bk_journals'), isFalse);
    expect(BooksCopy.isComplete(db), isFalse);
  });

  test('a school with 100,000 lines: in pages of 2,000, no page much bigger than asked, and fast', () async {
    final school = FakeSchool();
    for (var i = 1; i <= 50000; i++) {
      school.journal(i);
    }
    final db = Db.memory();
    final sw = Stopwatch()..start();
    var biggest = 0;
    await BooksCopy(db, (q) async {
      final a = await school.answer(q);
      final r = (a['rows'] as List).length;
      if (r > biggest) biggest = r;
      return a;
    }).run();
    expect(n(db, 'jlines'), 100000);
    expect(biggest, lessThanOrEqualTo(2000));
    expect(BooksCopy.isComplete(db), isTrue);
    expect(sw.elapsed.inSeconds, lessThan(60));
  });
}
