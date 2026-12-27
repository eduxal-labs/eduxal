import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:eduxal_core/eduxal_core.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// Where the files go; tests point it at a temporary folder.
Future<Directory> Function() storeRoot = () async => Directory(p.join((await getApplicationSupportDirectory()).path, 'eduxal_console'));

class _Sqlite implements ReadBacking {
  _Sqlite(this.db) {
    db.execute('PRAGMA journal_mode = WAL');
    db.execute('CREATE TABLE IF NOT EXISTS reads (key TEXT PRIMARY KEY, at INTEGER NOT NULL, stale INTEGER NOT NULL, content INTEGER NOT NULL, body TEXT, data BLOB)');
    db.execute('CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT)');
  }
  final Database db;

  String? meta(String k) {
    final r = db.select('SELECT v FROM meta WHERE k = ?', [k]);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  void setMeta(String k, String v) => db.execute('INSERT OR REPLACE INTO meta (k, v) VALUES (?, ?)', [k, v]);

  @override
  List<CacheRow> loadAll() => [
    for (final r in db.select('SELECT key, at, stale, content, body, data FROM reads'))
      CacheRow(r['key'] as String, r['at'] as int, body: r['body'] as String?, data: r['data'] as Uint8List?, stale: r['stale'] == 1, content: r['content'] == 1),
  ];

  @override
  void put(CacheRow r) => db.execute('INSERT OR REPLACE INTO reads (key, at, stale, content, body, data) VALUES (?, ?, ?, ?, ?, ?)', [r.key, r.at, r.stale ? 1 : 0, r.content ? 1 : 0, r.body, r.data]);

  @override
  void setStale(Iterable<String> keys, bool stale) {
    db.execute('BEGIN');
    for (final k in keys) {
      db.execute('UPDATE reads SET stale = ? WHERE key = ?', [stale ? 1 : 0, k]);
    }
    db.execute('COMMIT');
  }

  @override
  void remove(Iterable<String> keys) {
    db.execute('BEGIN');
    for (final k in keys) {
      db.execute('DELETE FROM reads WHERE key = ?', [k]);
    }
    db.execute('COMMIT');
  }

  @override
  void clear({bool contentOnly = false}) {
    db.execute(contentOnly ? 'DELETE FROM reads WHERE content = 1' : 'DELETE FROM reads');
    if (!contentOnly) db.execute("DELETE FROM meta WHERE k = 'seq'");
    if (contentOnly) db.execute('VACUUM');
  }
}

/// One file per user and server. Binding another user deletes every other file in the folder first.
class ConsoleStore {
  static _Sqlite? _open;
  static String? _user, _server;

  static Future<Directory> _dir(String server) async {
    final root = await storeRoot();
    return Directory(p.join(root.path, sha1.convert(server.codeUnits).toString().substring(0, 12)));
  }

  static bool get persistent => true;

  static Future<void> bind(ReadCache cache, {required String server, String? user}) async {
    if (user == null) return wipe(cache, server: server);
    if (_open != null && _user == user && _server == server) return;
    cache.detach();
    cache.wipe();
    _close();
    final dir = await _dir(server);
    await dir.create(recursive: true);
    final mine = '$user.db';
    for (final f in dir.listSync()) {
      final name = p.basename(f.path);
      if (f is File && !name.startsWith(mine)) {
        try {
          f.deleteSync();
        } catch (_) {}
      }
    }
    final db = _Sqlite(sqlite3.open(p.join(dir.path, mine)));
    // A file that is not for this user and server is never read.
    final owner = db.meta('owner');
    if (owner != null && owner != '$user@$server') db.clear();
    db.setMeta('owner', '$user@$server');
    _open = db;
    _user = user;
    _server = server;
    cache.attach(db);
    cache.saveContent = db.meta('saveLessons') == '1';
  }

  /// Closes the file without deleting it (the app stopping; tests starting again).
  static void release() {
    _close();
    _user = null;
    _server = null;
  }

  static void _close() {
    try {
      _open?.db.close();
    } catch (_) {}
    _open = null;
  }

  /// Sign-out, a session that ended, or access that was taken away: memory and disk are emptied.
  static Future<void> wipe(ReadCache cache, {required String server}) async {
    cache.detach();
    cache.wipe();
    cache.saveContent = false;
    _close();
    _user = null;
    _server = null;
    final dir = await _dir(server);
    if (await dir.exists()) {
      for (final f in dir.listSync()) {
        try {
          f.deleteSync(recursive: true);
        } catch (_) {}
      }
    }
  }

  static int? get seq => int.tryParse(_open?.meta('seq') ?? '');
  static void setSeq(int n) => _open?.setMeta('seq', '$n');

  static Future<void> setSaveLessons(ReadCache cache, bool on) async {
    cache.saveContent = on;
    _open?.setMeta('saveLessons', on ? '1' : '0');
    if (!on) cache.clearContent();
  }
}
