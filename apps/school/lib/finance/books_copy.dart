// The rows the school's books are made from and that the ordinary sync does not bring (journals, their lines, the lines of a bank statement and the
// ticks that match them), kept in the school's own file on the device so that Finance can work its answers out without the school. Filled in the
// background from GET books/rows: in pages, each page and where it got to written together (so a download that breaks goes on from where it stopped),
// first the whole table, then only what changed since the mark (changed rows, and the keys of removed ones). Nothing here blocks a screen.
// It goes with the file at sign out and at a reset, and by [BooksCopy.drop] when the school says the person may no longer read the books.

import 'dart:async';

import 'package:eduxal_core/eduxal_core.dart' show ApiError;

import '../data/db.dart';
import '../data/ids.dart';

typedef RowsFetch = Future<Map<String, Object?>> Function(Map<String, String> query);

/// The columns of each table of the copy, in the order the school sends them; `true` marks the ones that hold ids.
const _shape = <String, List<(String, bool)>>{
  'journals': [('id', true), ('number', false), ('day', false), ('kind', false), ('status', false), ('memo', false), ('source', false), ('ref', true), ('reverses', true), ('reason', false), ('staff', true), ('approver', true), ('created', false), ('posted', false)],
  'jlines': [('journal', true), ('position', false), ('account', true), ('party', true), ('department', true), ('debit', false), ('credit', false), ('memo', false)],
  'recon_lines': [('id', true), ('recon', true), ('day', false), ('text', false), ('amount', false), ('reference', false), ('journal', true), ('position', false), ('status', false)],
  'ticks': [('journal', true), ('position', false), ('recon', true), ('line', true), ('created', false)],
};
const _keys = <String, List<String>>{'journals': ['id'], 'jlines': ['journal', 'position'], 'recon_lines': ['id'], 'ticks': ['journal', 'position']};

class BooksCopy {
  BooksCopy(this.db, this.fetch, {this.limit = 2000});
  final Db db;
  final RowsFetch fetch;

  /// How many rows of a table one page asks for.
  final int limit;

  static const tables = ['journals', 'jlines', 'recon_lines', 'ticks'];

  /// The name of a table of the copy.
  static String name(String table) => 'bk_$table';

  static const _ddl = <String>[
    'CREATE TABLE IF NOT EXISTS bk_journals (id BLOB PRIMARY KEY, number INTEGER, day INTEGER NOT NULL, kind INTEGER NOT NULL, status INTEGER NOT NULL, memo TEXT NOT NULL, source TEXT, ref BLOB, reverses BLOB, reason TEXT, staff BLOB, approver BLOB, created INTEGER NOT NULL, posted INTEGER)',
    'CREATE INDEX IF NOT EXISTS bk_journals_day ON bk_journals (day)',
    'CREATE INDEX IF NOT EXISTS bk_journals_source ON bk_journals (source, ref)',
    'CREATE TABLE IF NOT EXISTS bk_jlines (journal BLOB NOT NULL, position INTEGER NOT NULL, account BLOB NOT NULL, party BLOB, department BLOB, debit INTEGER NOT NULL, credit INTEGER NOT NULL, memo TEXT, PRIMARY KEY (journal, position))',
    'CREATE INDEX IF NOT EXISTS bk_jlines_account ON bk_jlines (account)',
    'CREATE INDEX IF NOT EXISTS bk_jlines_party ON bk_jlines (party)',
    'CREATE TABLE IF NOT EXISTS bk_recon_lines (id BLOB PRIMARY KEY, recon BLOB NOT NULL, day INTEGER NOT NULL, text TEXT NOT NULL, amount INTEGER NOT NULL, reference TEXT, journal BLOB, position INTEGER, status INTEGER NOT NULL)',
    'CREATE INDEX IF NOT EXISTS bk_recon_lines_recon ON bk_recon_lines (recon)',
    'CREATE TABLE IF NOT EXISTS bk_ticks (journal BLOB NOT NULL, position INTEGER NOT NULL, recon BLOB NOT NULL, line BLOB, created INTEGER NOT NULL, PRIMARY KEY (journal, position))',
    'CREATE INDEX IF NOT EXISTS bk_ticks_recon ON bk_ticks (recon)',
    // where each table is: phase 0 the first pass (after = where it stopped), phase 1 kept up to date (mark = the last change taken)
    'CREATE TABLE IF NOT EXISTS bk_state (tbl TEXT PRIMARY KEY, phase INTEGER NOT NULL, after TEXT NOT NULL, mark INTEGER, rows INTEGER NOT NULL, updated INTEGER NOT NULL)',
  ];

  bool _running = false;

  /// Something changed in the copy (pages arrived, or it was dropped): for the page that shows progress.
  static final changed = StreamController<void>.broadcast(sync: true);

  void _ensure() {
    if (db.hasTable('bk_state')) return;
    db.tx(() {
      for (final s in _ddl) {
        db.execute(s);
      }
    });
  }

  ({int phase, String after, int? mark, int rows}) _state(String t) {
    final r = db.first('SELECT phase, after, mark, rows FROM bk_state WHERE tbl = ?', [t]);
    return r == null ? (phase: 0, after: '', mark: null, rows: 0) : (phase: r['phase'] as int, after: r['after'] as String, mark: r['mark'] as int?, rows: r['rows'] as int);
  }

  /// Every table has had its first pass: the answers can be worked out here.
  static bool isComplete(Db db) {
    try {
      if (!db.hasTable('bk_state')) return false;
      return db.count('SELECT count(*) FROM bk_state WHERE phase = 1') == tables.length;
    } catch (_) {
      return false;
    }
  }

  /// How far the first copy is, 0 to 1 (a table counts when it has had its first pass; the one in progress counts by the rows it has).
  static double progress(Db db) {
    try {
      if (!db.hasTable('bk_state')) return 0;
      var done = 0.0;
      for (final t in tables) {
        final r = db.first('SELECT phase, rows FROM bk_state WHERE tbl = ?', [t]);
        if (r == null) continue;
        done += r['phase'] == 1 ? 1 : 0.4;
      }
      return (done / tables.length).clamp(0, 1).toDouble();
    } catch (_) {
      return 0;
    }
  }

  /// Takes the whole copy away (sign out, a reset, or the right to read the books taken away).
  static void drop(Db db) {
    try {
      db.tx(() {
        for (final t in [...tables.map(name), 'bk_state']) {
          db.execute('DROP TABLE IF EXISTS $t');
        }
      });
      db.touch({'bk_state', ...tables.map(name)});
      changed.add(null);
    } catch (_) {}
  }

  /// One round: every table that is not up to date is brought up to date, page by page. Returns true when all is current. Errors
  /// (no connection, a broken download) are thrown after what had arrived is kept, so the next round goes on from there. Never two at once.
  Future<bool> run() async {
    if (_running) return false;
    _running = true;
    try {
      _ensure();
      for (final t in tables) {
        while (true) {
          final st = _state(t);
          final q = <String, String>{'table': t, 'since': '${st.phase == 0 ? 0 : st.mark ?? 0}', 'limit': '$limit', if (st.after.isNotEmpty) 'after': st.after};
          final Map<String, Object?> a;
          try {
            a = await fetch(q);
          } on ApiError catch (e) {
            if (e.status == 403 || e.status == 404) drop(db);
            rethrow;
          }
          if (a['reset'] == true) {
            // the school was put back to an earlier state: what is here is not its books any more
            drop(db);
            _ensure();
            continue;
          }
          final next = a['next'] as String?;
          _apply(t, st, a, next);
          // a first pass that ended goes on at once with what changed while it ran
          if (next == null && st.phase == 1) break;
          // let the screens breathe between pages
          await Future<void>.delayed(Duration.zero);
        }
      }
      return true;
    } finally {
      _running = false;
    }
  }

  void _apply(String t, ({int phase, String after, int? mark, int rows}) st, Map<String, Object?> a, String? next) {
    final shape = _shape[t]!, cols = [for (final c in shape) c.$1], ids = [for (final c in shape) c.$2];
    final rows = (a['rows'] as List? ?? const []).cast<List>();
    final removed = (a['removed'] as List? ?? const []).cast<String>();
    final into = name(t);
    final keys = _keys[t]!;
    db.tx(() {
      for (final r in rows) {
        db.execute('INSERT OR REPLACE INTO $into (${cols.join(', ')}) VALUES (${cols.map((_) => '?').join(', ')})', [
          for (var i = 0; i < cols.length; i++) ids[i] && r[i] != null ? bytesOf(r[i] as String) : r[i],
        ]);
      }
      for (final k in removed) {
        final parts = k.split(':');
        db.execute('DELETE FROM $into WHERE ${keys.map((c) => '$c = ?').join(' AND ')}', [for (var i = 0; i < keys.length; i++) i == 0 ? bytesOf(parts[0]) : int.parse(parts[1])]);
      }
      final mark = a['mark'] as int?;
      final first = st.phase == 0;
      // the first pass keeps the mark of its first page; a change pass moves the mark with each page
      final newMark = first ? (st.mark ?? mark) : (mark ?? st.mark);
      final phase = next == null ? 1 : st.phase;
      db.execute('INSERT OR REPLACE INTO bk_state (tbl, phase, after, mark, rows, updated) VALUES (?, ?, ?, ?, ?, ?)', [
        t,
        phase,
        next ?? '',
        newMark,
        st.rows + rows.length,
        DateTime.now().millisecondsSinceEpoch,
      ]);
    });
    db.touch({name(t), 'bk_state'});
    changed.add(null);
  }
}
