// A SQLite file on the device with change notifications, so screens re-read when the tables they
// show change (a sync batch, a local action, a rollback). Everything the app shows comes from here.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';

typedef Rec = Map<String, Object?>;

/// Set when a write failed because the device's storage is full.
final storageFull = ValueNotifier<bool>(false);

class Db {
  Db(this.raw) {
    raw.execute('PRAGMA journal_mode = WAL');
    raw.execute('PRAGMA foreign_keys = OFF');
  }

  factory Db.open(String path) => Db(sqlite3.open(path));
  factory Db.memory() => Db(sqlite3.openInMemory());

  final Database raw;
  final _bus = StreamController<Set<String>>.broadcast(sync: true);
  Set<String>? _pending;
  int _depth = 0;

  /// Tables changed since the last notification; screens listen and re-run their queries.
  Stream<Set<String>> get changes => _bus.stream;

  List<Rec> select(String sql, [List<Object?> args = const []]) =>
      [for (final r in raw.select(sql, args)) Map<String, Object?>.from(r)];

  Rec? first(String sql, [List<Object?> args = const []]) {
    final r = raw.select(sql, args);
    return r.isEmpty ? null : Map<String, Object?>.from(r.first);
  }

  Object? value(String sql, [List<Object?> args = const []]) {
    final r = raw.select(sql, args);
    return r.isEmpty ? null : r.first.values.first;
  }

  int count(String sql, [List<Object?> args = const []]) => (value(sql, args) as int?) ?? 0;

  void execute(String sql, [List<Object?> args = const []]) {
    try {
      raw.execute(sql, args);
    } on SqliteException catch (e) {
      // SQLITE_FULL: the device has no room left; screens show a warning (storageFull)
      if (e.resultCode == 13 || e.extendedResultCode & 0xff == 13) storageFull.value = true;
      rethrow;
    }
  }

  /// Runs `f` in one transaction; table notifications go out once, after commit.
  T tx<T>(T Function() f) {
    final outer = _depth == 0;
    if (outer) raw.execute('BEGIN IMMEDIATE');
    _depth++;
    try {
      final out = f();
      _depth--;
      if (outer) {
        raw.execute('COMMIT');
        _flush();
      }
      return out;
    } catch (_) {
      _depth--;
      if (outer) {
        raw.execute('ROLLBACK');
        _pending = null;
      }
      rethrow;
    }
  }

  /// Marks tables as changed; sent now, or after the open transaction commits.
  void touch(Iterable<String> tables) {
    (_pending ??= <String>{}).addAll(tables);
    if (_depth == 0) _flush();
  }

  void _flush() {
    final p = _pending;
    _pending = null;
    if (p != null && p.isNotEmpty) _bus.add(p);
  }

  bool hasTable(String name) => count("SELECT count(*) FROM sqlite_master WHERE type = 'table' AND name = ?", [name]) > 0;

  void close() {
    _bus.close();
    raw.close();
  }
}

/// Re-runs `query` whenever one of `tables` changes in `db`, and rebuilds with the result.
/// The query is synchronous (local SQLite), so there is no loading state.
class Watch<T> extends StatefulWidget {
  const Watch({super.key, required this.db, required this.tables, required this.query, required this.builder});
  final Db db;
  final Set<String> tables;
  final T Function(Db db) query;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<Watch<T>> createState() => _WatchState<T>();
}

class _WatchState<T> extends State<Watch<T>> {
  late T _value;
  StreamSubscription<Set<String>>? _sub;

  @override
  void initState() {
    super.initState();
    _run();
    _listen();
  }

  @override
  void didUpdateWidget(covariant Watch<T> old) {
    super.didUpdateWidget(old);
    if (old.db != widget.db) _listen();
    _run();
  }

  void _listen() {
    _sub?.cancel();
    _sub = widget.db.changes.listen((t) {
      if (widget.tables.isEmpty || t.any(widget.tables.contains)) setState(_run);
    });
  }

  void _run() {
    try {
      _value = widget.query(widget.db);
    } on SqliteException catch (e) {
      debugPrint('Watch query failed: $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
