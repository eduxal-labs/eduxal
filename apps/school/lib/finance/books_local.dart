// The books' answers worked out on the device, from the copy of the journals (books_copy.dart) and the tables the ordinary sync brings. The same answer
// as the school's (school/src/books.ts) for the same question, to the cent: the ported pages are proven against the school's own answers
// (test/books_local_test.dart, test/fixtures/books_*.json). What is not ported yet is asked of the school as before ([BooksLocal.has] says which).
// A person who may not see what people are paid gets "Pay" for those entries, as the school says it.

import '../data/db.dart';
import '../data/ids.dart';
import 'books_copy.dart';

const _far = 4102444800000;

class BooksLocal {
  BooksLocal(this.db, {required this.pay});
  final Db db;

  /// May this person see what each member of staff is paid?
  final bool pay;

  /// The pages that are worked out here.
  static const ported = {'trial', 'ledger', 'cashbook', 'journals', 'journal', 'statement', 'aging'};
  static bool has(String what) => ported.contains(what);

  /// True when the copy is there to answer from.
  bool get ready => BooksCopy.isComplete(db);

  // ---- small helpers ----

  int _int(Map<String, String> q, String k, [int? d]) {
    final v = q[k];
    if (v == null || v == '') {
      if (d == null) throw BooksLocalError('${k}_required');
      return d;
    }
    final n = num.tryParse(v);
    if (n == null || !n.isFinite) throw BooksLocalError('${k}_invalid');
    return n.truncate();
  }

  String _hex(Map<String, String> q, String k) {
    final v = q[k];
    if (v == null || !RegExp(r'^[0-9a-f]{24}$').hasMatch(v)) throw BooksLocalError('${k}_invalid');
    return v;
  }

  String? _optHex(Map<String, String> q, String k) => (q[k] ?? '').isEmpty ? null : _hex(q, k);

  final _names = <String, String>{};

  /// A student's, a supplier's, a person's or an account's name, in that order.
  String _name(Object? id) {
    final h = hexOf(id);
    if (h.isEmpty) return '';
    return _names[h] ??= () {
      final key = bytesOf(h);
      for (final t in const ['students', 'suppliers', 'users', 'accounts']) {
        final r = db.first('SELECT name FROM $t WHERE id = ?', [key]);
        if (r != null) return (r['name'] as String?) ?? '';
      }
      return '';
    }();
  }

  /// Entries about one person's pay, for someone who may not see what people are paid.
  bool _hidden(Object? source, Object? ref) {
    if (pay) return false;
    final s = source as String?;
    if (s == null || s.isEmpty) return false;
    if (s.startsWith('slip:')) return true;
    if (s != 'expense' || ref == null) return false;
    final e = db.first('SELECT id, salary, reverses FROM expenses WHERE id = ?', [ref]);
    if (e == null) return false;
    if (e['salary'] != null) return true;
    return db.first('SELECT 1 FROM advances WHERE expense = ? LIMIT 1', [e['reverses'] ?? e['id']]) != null;
  }

  Object? _h(Object? v) => v == null ? null : hexOf(v);

  // ---- the answer ----

  /// The answer for [what], or null when it is not worked out here.
  Map<String, Object?>? answer(String what, Map<String, String> q) {
    switch (what) {
      case 'trial':
        return _trial(q);
      case 'ledger':
        return _ledger(q);
      case 'cashbook':
        final id = _hex(q, 'bank');
        final m = db.first('SELECT id, name, kind, account, holder, "float" AS float FROM bankaccts WHERE id = ?', [bytesOf(id)]);
        if (m == null) throw BooksLocalError('not_found');
        final p = {...q, 'account': hexOf(m['account'])};
        return {
          'bank': {'id': hexOf(m['id']), 'name': m['name'], 'kind': m['kind'], 'float': m['float'], 'holder': _h(m['holder'])},
          ..._ledger(p),
        };
      case 'journals':
        return _journals(q);
      case 'journal':
        return _journal(q);
      case 'statement':
        return _statement(q);
      case 'aging':
        return _aging(q);
    }
    return null;
  }

  Map<String, Object?> _trial(Map<String, String> q) {
    final on = _int(q, 'on');
    final rows = db.select(
      'SELECT a.id, a.code, a.name, a.type, coalesce(s.n, 0) AS n FROM accounts a LEFT JOIN (SELECT l.account, sum(l.debit - l.credit) AS n FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE j.status = 1 AND j.day <= ? GROUP BY l.account) s ON s.account = a.id ORDER BY a.code',
      [on],
    ).where((r) => r['n'] != 0).map((r) {
      final n = r['n'] as int;
      return <String, Object?>{'id': hexOf(r['id']), 'code': r['code'], 'name': r['name'], 'type': r['type'], 'debit': n > 0 ? n : 0, 'credit': n < 0 ? -n : 0};
    }).toList();
    final d = rows.fold<int>(0, (t, r) => t + (r['debit'] as int)), c = rows.fold<int>(0, (t, r) => t + (r['credit'] as int));
    return {'on': on, 'rows': rows, 'debit': d, 'credit': c, 'balanced': d == c, 'difference': d - c};
  }

  Map<String, Object?> _ledger(Map<String, String> q) {
    final account = _hex(q, 'account');
    final acc = db.first('SELECT id, code, name, type FROM accounts WHERE id = ?', [bytesOf(account)]);
    if (acc == null) throw BooksLocalError('account_not_found');
    final from = _int(q, 'from', 0), to = _int(q, 'to', _far);
    final limit = _int(q, 'limit', 100) < 500 ? _int(q, 'limit', 100) : 500;
    final party = _optHex(q, 'party');
    final cursor = (q['cursor'] ?? '').split(':').map((e) => num.tryParse(e) ?? double.nan).toList();
    final has = cursor.length == 3;
    final where = 'l.account = ? AND j.status = 1 ${party != null ? 'AND l.party = ?' : ''}';
    List<Object?> args(List<Object?> extra) => [bytesOf(account), if (party != null) bytesOf(party), ...extra];
    final opening = db.count('SELECT coalesce(sum(l.debit - l.credit), 0) AS n FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE $where AND j.day < ?', args([from]));
    final rows = db.select(
      'SELECT j.id AS journal, j.number, j.day, j.memo, j.kind, j.source, j.ref, l.position, l.party, l.debit, l.credit, l.memo AS line FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE $where AND j.day >= ? AND j.day <= ? ${has ? 'AND (j.day > ? OR (j.day = ? AND (j.number > ? OR (j.number = ? AND l.position > ?))))' : ''} ORDER BY j.day, j.number, l.position LIMIT ?',
      args([from, to, if (has) ...[cursor[0], cursor[0], cursor[1], cursor[1], cursor[2]], limit + 1]),
    );
    final more = rows.length > limit;
    final page = rows.take(limit).toList();
    var running = opening;
    if (has) {
      running = opening +
          db.count(
            'SELECT coalesce(sum(l.debit - l.credit), 0) AS n FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE $where AND j.day >= ? AND (j.day < ? OR (j.day = ? AND (j.number < ? OR (j.number = ? AND l.position <= ?))))',
            args([from, cursor[0], cursor[0], cursor[1], cursor[1], cursor[2]]),
          );
    }
    final out = <Map<String, Object?>>[];
    for (final r in page) {
      running += (r['debit'] as int) - (r['credit'] as int);
      final h = _hidden(r['source'], r['ref']);
      out.add({
        'journal': hexOf(r['journal']),
        'number': r['number'],
        'day': r['day'],
        'memo': h ? 'Pay' : r['memo'],
        'kind': r['kind'],
        'source': h ? null : r['source'],
        'ref': h ? null : _h(r['ref']),
        'position': r['position'],
        'party': h ? null : _h(r['party']),
        'partyName': h ? '' : _name(r['party']),
        'debit': r['debit'],
        'credit': r['credit'],
        'line': h ? null : r['line'],
        'balance': running,
      });
    }
    final last = page.isEmpty ? null : page.last;
    final t = db.first('SELECT coalesce(sum(l.debit), 0) AS d, coalesce(sum(l.credit), 0) AS c FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE $where AND j.day >= ? AND j.day <= ?', args([from, to]))!;
    return {
      'account': {'id': hexOf(acc['id']), 'code': acc['code'], 'name': acc['name'], 'type': acc['type']},
      'opening': opening,
      'debit': t['d'],
      'credit': t['c'],
      'closing': opening + (t['d'] as int) - (t['c'] as int),
      'rows': out,
      'next': more && last != null ? '${last['day']}:${last['number']}:${last['position']}' : null,
    };
  }

  Map<String, Object?> _journals(Map<String, String> q) {
    final from = _int(q, 'from', 0), to = _int(q, 'to', _far), limit = _int(q, 'limit', 50) < 200 ? _int(q, 'limit', 50) : 200, status = _int(q, 'status', 1);
    final text = (q['text'] ?? q['q'] ?? '').trim().toLowerCase();
    final kind = (q['kind'] ?? '') == '' ? null : _int(q, 'kind');
    final cursor = (q['cursor'] ?? '').split(':').map((e) => num.tryParse(e) ?? double.nan).toList();
    final has = cursor.length == 2;
    final rows = db.select(
      'SELECT j.*, (SELECT coalesce(sum(debit), 0) FROM bk_jlines WHERE journal = j.id) AS total FROM bk_journals j WHERE j.status = ? AND j.day >= ? AND j.day <= ? ${kind != null ? 'AND j.kind = ?' : ''} ${text.isNotEmpty ? "AND lower(j.memo) LIKE '%' || ? || '%'" : ''} ${has ? 'AND (j.day < ? OR (j.day = ? AND coalesce(j.number, 1e12) < ?))' : ''} ORDER BY j.day DESC, coalesce(j.number, 1e12) DESC LIMIT ?',
      [status, from, to, if (kind != null) kind, if (text.isNotEmpty) text, if (has) ...[cursor[0], cursor[0], cursor[1]], limit + 1],
    );
    final more = rows.length > limit;
    final page = rows.take(limit).toList();
    final last = page.isEmpty ? null : page.last;
    final shown = [for (final r in page) (r: r, h: _hidden(r['source'], r['ref']))].where((e) => !(e.h && text.isNotEmpty));
    return {
      'journals': [
        for (final e in shown)
          {
            'id': hexOf(e.r['id']),
            'number': e.r['number'],
            'day': e.r['day'],
            'kind': e.r['kind'],
            'status': e.r['status'],
            'memo': e.h ? 'Pay' : e.r['memo'],
            'source': e.h ? null : e.r['source'],
            'ref': e.h ? null : _h(e.r['ref']),
            'reverses': _h(e.r['reverses']),
            'reason': e.r['reason'],
            'staff': _h(e.r['staff']),
            'staffName': _name(e.r['staff']),
            'approver': _h(e.r['approver']),
            'approverName': _name(e.r['approver']),
            'created': e.r['created'],
            'total': e.r['total'],
          },
      ],
      'next': more && last != null ? '${last['day']}:${last['number'] ?? '1000000000000'}' : null,
    };
  }

  Map<String, Object?> _journal(Map<String, String> q) {
    final id = _hex(q, 'id');
    final j = db.first('SELECT * FROM bk_journals WHERE id = ?', [bytesOf(id)]);
    if (j == null) throw BooksLocalError('journal_not_found');
    final h = _hidden(j['source'], j['ref']);
    final lines = [
      for (final l in db.select('SELECT * FROM bk_jlines WHERE journal = ? ORDER BY position', [bytesOf(id)]))
        {
          'position': l['position'],
          'account': hexOf(l['account']),
          'code': db.first('SELECT code FROM accounts WHERE id = ?', [l['account']])?['code'],
          'accountName': _name(l['account']),
          'party': h ? null : _h(l['party']),
          'partyName': h ? '' : _name(l['party']),
          'department': _h(l['department']),
          'departmentName': l['department'] == null ? '' : (db.first('SELECT name FROM departments WHERE id = ?', [l['department']])?['name'] ?? ''),
          'debit': l['debit'],
          'credit': l['credit'],
          'memo': h ? null : l['memo'],
        },
    ];
    final rev = db.first('SELECT id, number FROM bk_journals WHERE reverses = ?', [bytesOf(id)]);
    return {
      'journal': {
        'id': hexOf(j['id']),
        'number': j['number'],
        'day': j['day'],
        'kind': j['kind'],
        'status': j['status'],
        'memo': h ? 'Pay' : j['memo'],
        'source': h ? null : j['source'],
        'ref': h ? null : _h(j['ref']),
        'reverses': _h(j['reverses']),
        'reason': j['reason'],
        'staff': _h(j['staff']),
        'approver': _h(j['approver']),
        'created': j['created'],
        'posted': j['posted'],
        'staffName': _name(j['staff']),
        'approverName': _name(j['approver']),
        'reversedBy': rev == null ? null : {'id': hexOf(rev['id']), 'number': rev['number']},
      },
      'lines': lines,
      'debit': lines.fold<int>(0, (t, l) => t + (l['debit'] as int)),
      'credit': lines.fold<int>(0, (t, l) => t + (l['credit'] as int)),
    };
  }

  String? _tagAccount(String tag) {
    final r = db.first('SELECT id FROM accounts WHERE tag = ? ORDER BY builtin DESC LIMIT 1', [tag]);
    return r == null ? null : hexOf(r['id']);
  }

  Map<String, Object?> _statement(Map<String, String> q) {
    final supplier = _optHex(q, 'supplier');
    final party = supplier ?? _hex(q, 'student');
    final account = _tagAccount(supplier != null ? 'payable' : 'receivable')!;
    final from = _int(q, 'from', 0), to = _int(q, 'to', _far);
    final sign = supplier != null ? -1 : 1;
    final opening = sign * db.count('SELECT coalesce(sum(l.debit - l.credit), 0) AS n FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE l.account = ? AND l.party = ? AND j.status = 1 AND j.day < ?', [bytesOf(account), bytesOf(party), from]);
    var running = opening;
    final rows = <Map<String, Object?>>[];
    for (final r in db.select(
      'SELECT j.id AS journal, j.number, j.day, j.memo, j.kind, j.source, j.ref, l.debit, l.credit FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE l.account = ? AND l.party = ? AND j.status = 1 AND j.day >= ? AND j.day <= ? ORDER BY j.day, j.number, l.position',
      [bytesOf(account), bytesOf(party), from, to],
    )) {
      final debit = r['debit'] as int, credit = r['credit'] as int;
      running += sign * (debit - credit);
      var label = r['memo'] as String;
      if (r['source'] == 'payment') {
        final p = db.first('SELECT receipt FROM payments WHERE id = ?', [r['ref']]);
        final receipt = p?['receipt'];
        if (receipt != null && receipt != 0 && receipt != '') label = '$label · receipt $receipt';
      }
      rows.add({'journal': hexOf(r['journal']), 'number': r['number'], 'day': r['day'], 'memo': label, 'source': r['source'], 'ref': _h(r['ref']), 'charge': supplier != null ? credit : debit, 'paid': supplier != null ? debit : credit, 'balance': running});
    }
    final st = supplier != null ? db.first('SELECT name FROM suppliers WHERE id = ?', [bytesOf(party)]) : db.first('SELECT name, number FROM students WHERE id = ?', [bytesOf(party)]);
    return {
      'party': party,
      'name': st?['name'] ?? '',
      'number': supplier != null ? null : st?['number'],
      'from': from,
      'to': to,
      'opening': opening,
      'rows': rows,
      'charged': rows.fold<int>(0, (t, r) => t + (r['charge'] as int)),
      'paid': rows.fold<int>(0, (t, r) => t + (r['paid'] as int)),
      'closing': running,
    };
  }

  Map<String, Object?> _aging(Map<String, String> q) {
    final on = _int(q, 'on');
    final kind = q['kind'] == 'payable' ? 'payable' : 'receivable';
    final account = _tagAccount(kind)!;
    final rows = db.select('SELECT l.party, j.day, l.debit, l.credit FROM bk_jlines l JOIN bk_journals j ON j.id = l.journal WHERE l.account = ? AND j.status = 1 AND j.day <= ? AND l.party IS NOT NULL ORDER BY j.day, j.number', [bytesOf(account), on]);
    final by = <String, List<Map<String, Object?>>>{};
    for (final r in rows) {
      (by[hexOf(r['party'])] ??= []).add(r);
    }
    final out = <Map<String, Object?>>[];
    for (final e in by.entries) {
      final raise = kind == 'receivable' ? 'debit' : 'credit', settle = kind == 'receivable' ? 'credit' : 'debit';
      final items = [for (final r in e.value) if ((r[raise] as int) > 0) (day: r['day'] as int, left: r[raise] as int)];
      var pay = e.value.fold<int>(0, (t, r) => t + (r[settle] as int));
      final left = [for (final it in items) it.left];
      for (var i = 0; i < items.length; i++) {
        final take = pay < left[i] ? pay : left[i];
        left[i] -= take;
        pay -= take;
      }
      final b = [0, 0, 0, 0];
      for (var i = 0; i < items.length; i++) {
        if (left[i] <= 0) continue;
        final age = ((on - items[i].day) / 86400000).floor();
        b[age <= 30 ? 0 : age <= 60 ? 1 : age <= 90 ? 2 : 3] += left[i];
      }
      final total = b[0] + b[1] + b[2] + b[3];
      if (total == 0 && pay == 0) continue;
      final st = kind == 'receivable' ? db.first('SELECT number FROM students WHERE id = ?', [bytesOf(e.key)]) : null;
      out.add({'party': e.key, 'name': _name(e.key), if (st != null) 'number': st['number'], 'b0': b[0], 'b31': b[1], 'b61': b[2], 'b90': b[3], 'total': total, 'credit': pay});
    }
    // stable: by what is owed, biggest first, then by name as a person would sort it
    final order = [for (var i = 0; i < out.length; i++) (i, out[i])];
    order.sort((x, y) {
      final c = (y.$2['total'] as int).compareTo(x.$2['total'] as int);
      if (c != 0) return c;
      final n = localeCompare(x.$2['name'] as String, y.$2['name'] as String);
      return n != 0 ? n : x.$1.compareTo(y.$1);
    });
    final sorted = [for (final o in order) o.$2];
    int sum(String k) => sorted.fold<int>(0, (t, r) => t + (r[k] as int));
    return {'kind': kind, 'on': on, 'rows': sorted, 'total': sum('total'), 'buckets': [sum('b0'), sum('b31'), sum('b61'), sum('b90')], 'credit': sum('credit')};
  }
}

/// A refusal the school would have made too (a missing or wrong question).
class BooksLocalError implements Exception {
  BooksLocalError(this.code);
  final String code;
  @override
  String toString() => code;
}

/// How a person would order two names: letters without regard to capitals first (a before B), then lower case before upper, as the school's JavaScript does.
int localeCompare(String a, String b) {
  String fold(String s) => s.toLowerCase();
  final c = fold(a).compareTo(fold(b));
  if (c != 0) return c;
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] == a[i].toLowerCase() ? -1 : 1;
  }
  return a.length.compareTo(b.length);
}
