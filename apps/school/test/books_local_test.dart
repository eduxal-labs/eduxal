// The books worked out on the device must give the school's own answer, to the cent, for the same question. test/fixtures/books_ledger.json is made by the
// school's own test (services: test/books-fixture.mjs) over made-up books with every kind of money event: the rows the answers are made from, the
// ordinary tables, and the school's answers to many questions. Here the rows are copied the way a device copies them, and every answer is compared.
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/finance/books_copy.dart';
import 'package:eduxal_school/finance/books_local.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

Object? same(Object? a, Object? b, String at, List<String> bad) {
  if (a is Map && b is Map) {
    for (final k in {...a.keys, ...b.keys}) {
      // a key the school leaves out (undefined) is the same as none
      if (!a.containsKey(k) && b[k] == null || !b.containsKey(k) && a[k] == null) continue;
      if (!a.containsKey(k) || !b.containsKey(k)) {
        bad.add('$at.$k missing on one side: ${a[k]} / ${b[k]}');
        continue;
      }
      same(a[k], b[k], '$at.$k', bad);
    }
  } else if (a is List && b is List) {
    if (a.length != b.length) {
      bad.add('$at has ${a.length} / ${b.length} items');
      return null;
    }
    for (var i = 0; i < a.length; i++) {
      same(a[i], b[i], '$at[$i]', bad);
    }
  } else if (a != b) {
    bad.add('$at: $a / $b');
  }
  return null;
}

void main() {
  test('every answer of the school that is worked out here is the same, to the cent', () async {
    final fx = jsonDecode(File('test/fixtures/books_ledger.json').readAsStringSync()) as Map<String, dynamic>;
    final s = await memorySchool();
    final db = s.db;
    // the ordinary tables the school's devices have
    for (final e in (fx['tables'] as Map<String, dynamic>).entries) {
      final cols = {for (final r in catalogueRaw['resources'] as List) if (r['name'] == e.key) for (final c in r['table']['columns'] as List) c['name'] as String: c['type'] as String};
      for (final row in (e.value as List)) {
        insertRow(db, e.key, {for (final c in (row as Map).entries) if (cols.containsKey(c.key)) c.key: cols[c.key] == 'id' && c.value is String ? bytesOf(c.value as String) : (cols[c.key] == 'bool' ? (c.value == true ? 1 : 0) : c.value)});
      }
    }
    // the rows of the books, copied the way a device copies them (pages of 7)
    final rows = fx['rows'] as Map<String, dynamic>;
    final copy = BooksCopy(db, (q) async {
      final t = q['table']!, all = (rows[t]['rows'] as List), limit = int.parse(q['limit']!), at = q['after'] == null ? 0 : int.parse(q['after']!);
      final page = all.skip(at).take(limit).toList();
      return {'table': t, 'cols': rows[t]['cols'], 'rows': page, 'removed': [], 'next': at + limit < all.length ? '${at + limit}' : null, 'mark': 0, 'reset': false};
    }, limit: 7);
    await copy.run();
    expect(BooksCopy.isComplete(db), isTrue);
    expect(db.count('SELECT count(*) FROM bk_journals'), (rows['journals']['rows'] as List).length);

    final local = BooksLocal(db, pay: true);
    var asked = 0;
    final bad = <String>[];
    final byWhat = <String, int>{};
    for (final c in fx['cases'] as List) {
      final what = c['what'] as String;
      if (!BooksLocal.has(what)) continue;
      final q = (c['q'] as Map).cast<String, String>();
      final ours = jsonDecode(jsonEncode(local.answer(what, q)));
      final expected = c['answer'];
      final here = <String>[];
      same(ours, expected, '$what?${q.entries.map((e) => '${e.key}=${e.value}').join('&')}', here);
      bad.addAll(here.take(3));
      asked++;
      byWhat[what] = (byWhat[what] ?? 0) + 1;
    }
    expect(bad, isEmpty);
    expect(asked, greaterThan(150));
    for (final w in BooksLocal.ported) {
      expect(byWhat[w] ?? 0, greaterThan(0), reason: 'the school was asked $w');
    }
  });
}
