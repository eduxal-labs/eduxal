// The user file (User Schema on the device): who is signed in, which schools they belong to, and
// per-school sync state. Read on start, so the schools list opens without internet.

import 'dart:convert';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:path/path.dart' as p;

import 'db.dart';

class UserStore {
  UserStore(this.db) {
    db.execute('''CREATE TABLE IF NOT EXISTS schools (
      id TEXT PRIMARY KEY,         -- hex
      name TEXT NOT NULL,
      slug TEXT,
      kind INTEGER,
      country TEXT,
      owner INTEGER NOT NULL DEFAULT 0,
      membership INTEGER NOT NULL, -- 0 invited, 1 active
      status INTEGER,              -- school status
      logo INTEGER,                -- logo stamp, null = none
      joined INTEGER,              -- when accepted on this device (queued accept)
      created INTEGER
    )''');
    db.execute('CREATE TABLE IF NOT EXISTS kv (k TEXT PRIMARY KEY, v TEXT)');
  }

  factory UserStore.open(String dir) => UserStore(Db.open(p.join(dir, 'user.db')));

  final Db db;

  List<Rec> schools() => db.select('SELECT * FROM schools ORDER BY membership, name');

  Rec? school(String id) => db.first('SELECT * FROM schools WHERE id = ?', [id]);

  /// Replaces the list with what the System API says (memberships with status 0 or 1).
  /// Returns schools that disappeared, so their files can be removed.
  List<String> setSchools(List<Json> items) {
    final gone = <String>[];
    db.tx(() {
      final keep = {for (final m in items) m.str('school')};
      for (final r in db.select('SELECT id FROM schools')) {
        if (!keep.contains(r['id'])) gone.add(r['id'] as String);
      }
      for (final g in gone) {
        db.execute('DELETE FROM schools WHERE id = ?', [g]);
      }
      for (final m in items) {
        db.execute(
          '''INSERT INTO schools (id, name, slug, kind, country, owner, membership, status, logo, created)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON CONFLICT (id) DO UPDATE SET name = excluded.name, slug = excluded.slug, kind = excluded.kind,
               country = excluded.country, owner = excluded.owner, membership = excluded.membership,
               status = excluded.status, logo = coalesce(excluded.logo, schools.logo), created = excluded.created''',
          [
            m.str('school'),
            m.str('name'),
            m['slug'],
            m['kind'],
            m['country'],
            m['owner'] == 1 || m['owner'] == true ? 1 : 0,
            m['status'],
            m['school_status'],
            m['logo'],
            m['created'],
          ],
        );
      }
      db.touch(['schools']);
    });
    return gone;
  }

  void setMembership(String school, int status) {
    db.execute('UPDATE schools SET membership = ?, joined = ? WHERE id = ?', [status, status == 1 ? DateTime.now().millisecondsSinceEpoch : null, school]);
    db.touch(['schools']);
  }

  void removeSchool(String school) {
    db.execute('DELETE FROM schools WHERE id = ?', [school]);
    db.touch(['schools']);
  }

  String? get(String k) => db.value('SELECT v FROM kv WHERE k = ?', [k]) as String?;
  void put(String k, String? v) {
    if (v == null) {
      db.execute('DELETE FROM kv WHERE k = ?', [k]);
    } else {
      db.execute('INSERT INTO kv (k, v) VALUES (?, ?) ON CONFLICT (k) DO UPDATE SET v = excluded.v', [k, v]);
    }
    db.touch(['kv']);
  }

  /// Every kv entry whose key starts with [prefix], as JSON.
  Map<String, Json> jsonWith(String prefix) {
    final out = <String, Json>{};
    for (final r in db.select('SELECT k, v FROM kv WHERE substr(k, 1, ?) = ?', [prefix.length, prefix])) {
      try {
        out[r['k'] as String] = (jsonDecode(r['v'] as String) as Map).cast<String, dynamic>();
      } catch (_) {}
    }
    return out;
  }

  Json? getJson(String k) {
    final s = get(k);
    if (s == null) return null;
    try {
      return (jsonDecode(s) as Map).cast<String, dynamic>();
    } catch (_) {
      return null;
    }
  }

  void putJson(String k, Json? v) => put(k, v == null ? null : jsonEncode(v));

  void clear() {
    db.tx(() {
      db.execute('DELETE FROM schools');
      db.execute('DELETE FROM kv');
      db.touch(['schools', 'kv']);
    });
  }
}
