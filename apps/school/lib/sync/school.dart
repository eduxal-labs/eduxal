// One school on this device: its SQLite file (the user's share of the school) and the live
// connection to the school's Durable Object. Screens read `db`; user operations go through `act`.
//
// Offline-first: `act` writes the local effect at once (with an undo record) and queues the action
// in `changes` (status 0 pending). When connected, pending actions are sent in order; the school
// answers applied (2) or rejected (3). A rejection rolls the local effect back and shows on Today.
// Rows from the school are applied as they arrive. The first download is reset, rows, ready; the
// seq and token are stored (in the user file) at each ready and sent back on reconnect, so the school
// replays only what is new. A reset (also sent when the user's access changes) clears the school's
// rows on this device but keeps pending actions.

import '../screens/care_logic.dart' show careReasons;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../data/catalogue.dart';
import '../data/access.dart';
import '../data/db.dart';
import '../data/ids.dart';
import '../data/schema.dart';
import '../env.dart';
import '../data/user_store.dart';
import '../proto/sync.pb.dart' as pb;
import 'frames.dart';

enum Link { offline, connecting, syncing, live }

/// Records the rows an action changes locally, so a rejection can put them back.
class Local {
  Local._(this._db, this._schema);
  final Db _db;
  final Schema _schema;
  final List<Map<String, Object?>> undo = [];
  final Set<String> touched = {};

  Map<String, Object?> _pk(String table, Map<String, Object?> row) {
    final t = _schema.tables[table]!;
    return {for (final k in t.pk) k: row[k]};
  }

  Map<String, Object?>? _before(String table, Map<String, Object?> pk) {
    final where = pk.keys.map((k) => '"$k" = ?').join(' AND ');
    return _db.first('SELECT * FROM "$table" WHERE $where', pk.values.toList());
  }

  /// Inserts or updates one row (only the given columns change on update).
  void put(String table, Map<String, Object?> row0) {
    final pk = _pk(table, row0);
    final before = _before(table, pk);
    undo.add({'t': table, 'pk': _enc(pk), 'before': _enc(before)});
    // partial rows update an existing row: merge so NOT NULL columns keep their values; a new row
    // gets stand-ins for required columns the screen did not set (the school's row replaces it)
    final row = before == null ? {..._standIns(table, row0), ...row0} : {...before, ...row0};
    final cols = row.keys.map((k) => '"$k"').join(', ');
    final qs = List.filled(row.length, '?').join(', ');
    final upd = row.keys.where((k) => !pk.containsKey(k)).map((k) => '"$k" = excluded."$k"').join(', ');
    _db.execute(
      'INSERT INTO "$table" ($cols) VALUES ($qs) ON CONFLICT (${pk.keys.map((k) => '"$k"').join(', ')}) DO ${upd.isEmpty ? 'NOTHING' : 'UPDATE SET $upd'}',
      row.values.toList(),
    );
    touched.add(table);
  }

  Map<String, Object?> _standIns(String table, Map<String, Object?> row) {
    final t = _schema.tables[table]!;
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      for (final c in t.columns.values)
        if (t.required.contains(c.$1) && row[c.$1] == null && c.$2 != 'BLOB') c.$1: c.$2 == 'TEXT' ? '' : (c.$1 == 'created' || c.$1 == 'updated' ? now : 0),
    };
  }

  void remove(String table, Map<String, Object?> pk) {
    undo.add({'t': table, 'pk': _enc(pk), 'before': _enc(_before(table, pk))});
    final where = pk.keys.map((k) => '"$k" = ?').join(' AND ');
    _db.execute('DELETE FROM "$table" WHERE $where', pk.values.toList());
    touched.add(table);
  }
}

Object? _enc(Map<String, Object?>? m) => m == null
    ? null
    : {
        for (final e in m.entries) e.key: e.value is Uint8List ? {'b': base64.encode(e.value as Uint8List)} : e.value,
      };
Map<String, Object?>? _dec(Object? m) =>
    m == null ? null : {for (final e in (m as Map).entries) e.key as String: e.value is Map ? base64.decode((e.value as Map)['b'] as String) : e.value};

class SchoolSync extends ChangeNotifier {
  SchoolSync._(this.id, this.db, this.tokens, this.schema, this.store);

  static SchoolSync open(String id, String dir, TokenStore tokens, UserStore store) {
    final db = Db.open(p.join(dir, 'school_$id.db'));
    final schema = Schema.current!;
    schema.apply(db);
    return SchoolSync._(id, db, tokens, schema, store);
  }

  /// A stand-in that keeps nothing on disk: what screens still on their way out get after
  /// signing out, so they cannot create the school's file again once it was wiped.
  static SchoolSync memory(String id, TokenStore tokens, UserStore store) {
    final db = Db.memory();
    final schema = Schema.current!;
    schema.apply(db);
    return SchoolSync._(id, db, tokens, schema, store).._closed = true;
  }

  static Future<void> deleteFiles(String id, String dir) async {
    for (final s in ['', '-wal', '-shm']) {
      final f = File(p.join(dir, 'school_$id.db$s'));
      if (await f.exists()) await f.delete();
    }
  }

  final String id;
  final Db db;
  final TokenStore tokens;
  final Schema schema;
  final UserStore store;

  Link link = demoMode ? Link.live : Link.offline;

  /// Called after transfers or guardians rows arrive (the session remembers children who leave).
  void Function(SchoolSync)? onTransfers;

  /// Called after live changes (not a fresh download) are stored.
  void Function(SchoolSync)? onLive;

  /// Called when the school refuses a change, with what the person did and why it was refused in plain words. The change is undone on this
  /// device and listed on Home; this also tells the person where they are, at once, so a refused action never just disappears. Screens may
  /// replace it (a test listens here); the default is a message over whatever is open.
  void Function(String what, String why) onRefused = _tellRefused;
  WebSocketChannel? _ch;
  StreamSubscription? _sub;
  Timer? _retry;
  int _backoff = 1;
  bool _closed = false;
  bool _wanted = false;

  /// Between a reset and its ready: rows are a fresh download, the seq is not stored yet.
  bool _snapshot = false;

  Catalogue get _cat => Catalogue.current!;

  /// Actions on this device the school has not confirmed yet.
  int get waiting => db.count('SELECT count(*) FROM changes WHERE status IN (0, 1)');

  /// Where this device is: {seq, token}; null until the first download finished.
  Json? get _cursor => store.getJson('sync:$id');

  /// The school's last Ready: {owner, user, can: [grants]}; drives what the app shows.
  Json? get ready => store.getJson('ready:$id');

  /// True until the first full download of this school's share has arrived.
  bool get downloading => _cursor == null && !demoMode;

  /// Between a reset and its Ready (access changed): rows are being sent again.
  bool get resetting => _snapshot;

  // ---------- connection ----------

  void connect() {
    _wanted = true;
    if (_closed || _ch != null || tokens.value == null || syncBase.isEmpty || demoMode) return;
    link = Link.connecting;
    notifyListeners();
    try {
      final ch = IOWebSocketChannel.connect(
        Uri.parse('$syncBase/schools/$id/sync'),
        headers: {'authorization': 'Bearer ${tokens.value!.access}'},
        connectTimeout: const Duration(seconds: 15),
        // a link that died without closing (Wi-Fi gone) is noticed within ~40 s, not never
        pingInterval: const Duration(seconds: 20),
      );
      _ch = ch;
      ch.ready.then((_) {
        _backoff = 1;
        link = Link.syncing;
        notifyListeners();
        final c = _cursor;
        ch.sink.add(upFrame(Up.resume, (c?['seq'] as int?) ?? 0, 0, 0, pb.Resume(token: (c?['token'] as String?) ?? '').writeToBuffer()));
        _sendPending();
      }, onError: (Object e) => _lost());
      _sub = ch.stream.listen(
        (m) {
          if (m is List<int>) _onFrame(m is Uint8List ? m : Uint8List.fromList(m));
        },
        onDone: _lost,
        onError: (_) => _lost(),
      );
    } catch (_) {
      _lost();
    }
  }

  void _lost() {
    _sub?.cancel();
    _sub = null;
    _ch = null;
    _snapshot = false;
    link = Link.offline;
    // anything sent but not answered goes again on reconnect (the school ignores repeats)
    if (!_closed) db.execute('UPDATE changes SET status = 0 WHERE status = 1');
    notifyListeners();
    if (_closed || !_wanted) return;
    // a 401 on upgrade usually means an expired access token: refresh before the next try
    if (tokens.value != null && tokens.value!.expires > 0 && tokens.value!.expires < DateTime.now().millisecondsSinceEpoch + 30000) {
      onTokenExpired?.call();
    }
    _retry?.cancel();
    _retry = Timer(Duration(seconds: _backoff), connect);
    // capped low: a network that comes back is used within seconds (NetWatch also retries at once)
    _backoff = (_backoff * 2).clamp(1, 15);
  }

  /// Set by the session: refreshes the access token.
  Future<bool> Function()? onTokenExpired;

  /// Tries to reconnect now (sync button).
  void syncNow() {
    _retry?.cancel();
    _backoff = 1;
    if (_ch == null) connect();
  }

  void _sendPending() {
    final ch = _ch;
    if (ch == null) return;
    for (final c in db.select('SELECT id, "table", action, "values" FROM changes WHERE status = 0 AND "table" >= 0 AND action >= 0 ORDER BY created, rowid')) {
      final v = jsonDecode((c['values'] as String?) ?? '{}') as Map;
      final args = base64.decode((v['args'] as String?) ?? '');
      ch.sink.add(upFrame(Up.action, changeNo(c['id']), c['table'] as int, c['action'] as int, args));
      db.execute('UPDATE changes SET status = 1 WHERE id = ?', [c['id']]);
    }
    db.touch({'changes'});
    notifyListeners();
  }

  /// The u64 on the wire for a change id: the last 8 bytes of its 12-byte id.
  static int changeNo(Object? id) => ByteData.sublistView(id as Uint8List, 4).getUint64(0);

  // ---------- incoming ----------

  /// Hands a frame from the school to this engine as if it had just arrived (tests answer an action this way).
  @visibleForTesting
  void handleFrame(Uint8List b) => _onFrame(b);

  void _onFrame(Uint8List b) {
    final f = DownFrame.parse(b);
    if (f == null) return;
    try {
      switch (f.kind) {
        case Down.changes:
          _applyBatch(pb.Batch.fromBuffer(f.body), f.seq);
        case Down.ack:
          _answer(pb.Result.fromBuffer(f.body), ok: true);
        case Down.reject:
          _answer(pb.Result.fromBuffer(f.body), ok: false);
        case Down.reset:
          _snapshot = true;
          schema.wipe(db);
        case Down.ready:
          _ready(pb.Ready.fromBuffer(f.body), f.seq);
      }
    } catch (e) {
      debugPrint('sync frame ${f.kind} failed: $e');
    }
    notifyListeners();
  }

  void _applyBatch(pb.Batch batch, int seq) {
    final touched = <String>{};
    db.tx(() {
      for (final r in batch.rows) {
        final table = _cat.id(r.resource)?.table;
        final def = table == null ? null : schema.tables[table];
        if (def == null) continue;
        final row = <String, Object?>{};
        for (final f in r.fields) {
          final col = def.columns[f.column];
          if (col == null) continue;
          row[col.$1] = switch (f.whichValue()) {
            pb.Field_Value.int_2 => f.int_2.toInt(),
            pb.Field_Value.text => f.text,
            pb.Field_Value.blob => Uint8List.fromList(f.blob),
            _ => null,
          };
        }
        if (def.pk.any((k) => row[k] == null)) continue;
        if (r.deleted) {
          db.execute('DELETE FROM "$table" WHERE ${def.pk.map((k) => '"$k" = ?').join(' AND ')}', [for (final k in def.pk) row[k]]);
        } else {
          // upserts carry every visible column; absent means null
          final cols = def.columns.values.map((c) => c.$1).toList();
          db.execute('INSERT OR REPLACE INTO "$table" (${cols.map((c) => '"$c"').join(', ')}) VALUES (${List.filled(cols.length, '?').join(', ')})', [
            for (final c in cols) row[c],
          ]);
        }
        touched.add(table!);
      }
      db.touch(touched);
    });
    if (!_snapshot && _cursor != null) store.putJson('sync:$id', {..._cursor!, 'seq': seq});
    if (touched.contains('transfers') || touched.contains('guardians')) onTransfers?.call(this);
    if (!_snapshot) onLive?.call(this);
  }

  void _ready(pb.Ready r, int seq) {
    _snapshot = false;
    store.putJson('sync:$id', {'seq': seq, 'token': r.token});
    store.putJson('ready:$id', {
      'owner': r.owner,
      'user': hexOf(r.user),
      'time': r.time.toInt(),
      if (r.hasKind()) 'kind': r.kind.toInt(),
      if (r.hasTest()) 'test': r.test.toInt(),
      'can': [
        for (final g in r.can)
          Grant(
            g.resource.toInt(),
            g.action.toInt(),
            g.scope.toInt(),
            g.hasObject() ? hexOf(g.object) : null,
            g.hasGuard() ? g.guard.toInt() : null,
            g.hasRule() ? g.rule.toInt() : null,
            path: g.hasPath() ? g.path : null,
          ).toJson(),
      ],
    });
    link = Link.live;
    db.touch({'_ready'});
    _watchExpiry(r.user);
    onLive?.call(this);
  }

  /// A role held until a time (register cover, a temporary bursar): when it ends, recompute what
  /// the app shows and ask the school for a fresh Ready, which no longer lists it.
  Timer? _expiry;
  void _watchExpiry(List<int> me) {
    _expiry?.cancel();
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = db.value('SELECT min(expires) FROM relations WHERE kind = 0 AND holder = ? AND expires > ?', [me, now]) as int?;
    if (next == null) return;
    _expiry = Timer(Duration(milliseconds: next - now + 250), () {
      if (_closed) return;
      db.touch({'_ready'});
      _backoff = 1;
      _ch?.sink.close();
    });
  }

  /// An owner who is refused by the two-person rule is told where the small-school switch is.
  String _withSwitchHint(String code, String message, String why) =>
      (relaxHintCodes.contains(code) || relaxHintWords.hasMatch(message)) && ready?['owner'] == true ? '$why $relaxHint' : why;

  void _answer(pb.Result r, {required bool ok}) {
    final change = r.change.toInt();
    final refused = <(String, String)>[];
    for (final c in db.select('SELECT id, "values" FROM changes WHERE status IN (0, 1)')) {
      if (changeNo(c['id']) != change) continue;
      if (ok) {
        db.execute('UPDATE changes SET status = 2, "values" = NULL WHERE id = ?', [c['id']]);
      } else {
        _rollback(c);
        final why = _withSwitchHint(r.error, r.message, plainReason(r.error, r.message));
        db.execute('UPDATE changes SET status = 3, code = ?, error = ? WHERE id = ?', [r.error, why, c['id']]);
        refused.add((((jsonDecode((c['values'] as String?) ?? '{}') as Map)['what'] as String?) ?? 'A change', why));
      }
      db.touch({'changes'});
    }
    // applied rows are history; keep the last day for "waiting to sync" tags to settle
    db.execute('DELETE FROM changes WHERE status = 2 AND created < ?', [DateTime.now().millisecondsSinceEpoch - 86400000]);
    // Said last, once everything is stored: telling the person must never stop the screen from catching up.
    for (final (what, why) in refused) {
      try {
        onRefused(what, why);
      } catch (e) {
        debugPrint('could not tell the person about a refusal: $e');
      }
    }
  }

  /// For tests: the school's answer to a change, as if the frame had arrived.
  @visibleForTesting
  void answerForTest(pb.Result r, {required bool ok}) {
    _answer(r, ok: ok);
    notifyListeners();
  }

  void _rollback(Map<String, Object?> change) {
    final v = jsonDecode((change['values'] as String?) ?? '{}') as Map;
    final undo = (v['undo'] as List?) ?? const [];
    db.tx(() {
      final touched = <String>{};
      for (final u in undo.reversed) {
        final t = u['t'] as String;
        final pk = _dec(u['pk'])!;
        final before = _dec(u['before']);
        db.execute('DELETE FROM "$t" WHERE ${pk.keys.map((k) => '"$k" = ?').join(' AND ')}', pk.values.toList());
        if (before != null) {
          db.execute('INSERT INTO "$t" (${before.keys.map((k) => '"$k"').join(', ')}) VALUES (${List.filled(before.length, '?').join(', ')})', before.values.toList());
        }
        touched.add(t);
      }
      db.touch(touched);
    });
  }

  // ---------- outgoing ----------

  /// Does one user operation: writes its local effect now and queues it for the school.
  /// `what` is how the user would say it ("Took the 7 Blue register"), shown if the school refuses.
  /// Returns true when it went out at once, false when it waits for the connection.
  bool act(String table, String action, GeneratedMessage? args, {required String what, void Function(Local l)? local}) {
    final res = _cat.table(table);
    final act = res?.action(action);
    assert(res != null && act != null, 'unknown action $table.$action');
    final l = Local._(db, schema);
    db.tx(() {
      try {
        local?.call(l);
      } catch (e) {
        // the local preview could not be written (e.g. a row the device does not have yet): the
        // action still goes to the school, and its rows arrive from there
        debugPrint('local effect of $table.$action failed: $e');
      }
      db.execute('INSERT INTO changes (id, "table", action, "values", status, created) VALUES (?, ?, ?, ?, 0, ?)', [
        newId(),
        res?.id ?? -1,
        act?.id ?? -1,
        jsonEncode({'what': what, 'resource': table, 'name': action, 'args': base64.encode(args?.writeToBuffer() ?? const []), 'undo': l.undo}),
        DateTime.now().millisecondsSinceEpoch,
      ]);
      db.touch({...l.touched, 'changes'});
    });
    notifyListeners();
    if (_ch != null && link != Link.offline) {
      _sendPending();
      return true;
    }
    return false;
  }

  /// Tests say the school is reachable (or not) without a socket; null leaves it to the real connection.
  @visibleForTesting
  bool? forceOnline;

  bool get online => forceOnline ?? (_ch != null && link != Link.offline);

  /// [online] as a listenable that changes only when it flips: screens rebuild on it (School).
  final onlineNow = ValueNotifier<bool>(demoMode);

  @override
  void notifyListeners() {
    final o = demoMode || online;
    if (onlineNow.value != o) onlineNow.value = o;
    super.notifyListeners();
  }

  /// A refused change: what the user did, why, and how much was undone.
  Map<String, Object?>? rejected(String changeHex) {
    final c = db.first('SELECT id, "values", error, code, created FROM changes WHERE id = ?', [bytesOf(changeHex)]);
    if (c == null) return null;
    final v = jsonDecode((c['values'] as String?) ?? '{}') as Map;
    return {'what': v['what'], 'why': c['error'], 'code': c['code'], 'created': c['created'], 'undone': ((v['undo'] as List?) ?? const []).length};
  }

  /// Sends a refused change again as a new change (without its local effect).
  void retry(String changeHex) {
    db.tx(() {
      final c = db.first('SELECT "table", action, "values" FROM changes WHERE id = ?', [bytesOf(changeHex)]);
      if (c == null) return;
      final v = jsonDecode((c['values'] as String?) ?? '{}') as Map;
      v['undo'] = const [];
      db.execute('DELETE FROM changes WHERE id = ?', [bytesOf(changeHex)]);
      db.execute('INSERT INTO changes (id, "table", action, "values", status, created) VALUES (?, ?, ?, ?, 0, ?)', [
        newId(),
        c['table'],
        c['action'],
        jsonEncode(v),
        DateTime.now().millisecondsSinceEpoch,
      ]);
      db.touch({'changes'});
    });
    _sendPending();
    notifyListeners();
  }

  void discard(String changeHex) {
    db.execute('DELETE FROM changes WHERE id = ?', [bytesOf(changeHex)]);
    db.touch({'changes'});
    notifyListeners();
  }

  /// Waits until nothing is waiting, or `max` passes (used before signing out).
  Future<void> flush(Duration max) async {
    if (waiting == 0 || _ch == null) return;
    final end = DateTime.now().add(max);
    while (waiting > 0 && DateTime.now().isBefore(end) && _ch != null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    _expiry?.cancel();
    await _sub?.cancel();
    await _ch?.sink.close();
    db.close();
  }
}

/// The refusals the switch can lift (never a damage charge you reported yourself), and the sentence that tells an owner where it is.
const relaxHintCodes = {'own_request', 'approver_releases', 'approver_pays', 'own_salary', 'own_run'};
final relaxHintWords = RegExp(r'your own (request|salary)|approved cannot also|someone else must approve the run|someone other than the requester|you are paid in this run|you cannot (do this for|pay) your own', caseSensitive: false);
const relaxHint = 'To let one person do every step, go to Finance, then Settings.';

/// Why the school refused a change, in words for people: the school's message when it gave one,
/// otherwise words for the code (never the code itself).
void _tellRefused(String what, String why) => toast('Not done: $why', bad: true);

String plainReason(String code, String message) {
  String sentence(String m) {
    final t = m.trim();
    if (t.isEmpty) return t;
    final c = '${t[0].toUpperCase()}${t.substring(1)}';
    return RegExp(r'[.!?]$').hasMatch(c) ? c : '$c.';
  }

  const known = {
    ...careReasons,
    'forbidden': 'You do not have permission to do this.',
    ...financeReasons,
    'owners_only': 'Only an owner of the school can do this.',
    'not_a_member': 'This person is not a member of the school.',
    'bad_args': 'Something in this change was not filled in correctly.',
    'unknown_action': 'This version of the app sent something the school does not know. Update the app.',
    'version': 'This version of the app is too old for the school. Update the app.',
    'unavailable': 'This is not available yet.',
    'not_built_yet': 'This is not available yet.',
    'register_taken': 'The register for that day was already taken. Reopen it to change it.',
    'exam_wrong_status': 'The exam is not at the right stage for this.',
    'not_a_draft': 'Only a draft can be changed.',
    'invoice_closed': 'This invoice is already paid or cancelled.',
    'stream_closed': 'This class is closed.',
    'term_in_use': 'The term is in use and cannot be removed.',
    'period_in_use': 'The period is in use on a timetable.',
    'schedule_in_use': 'Classes or a short version still use these bell times.',
    'already_member': 'They are already a member of the school.',
    'test_school': 'This is a Test school: it cannot send messages or take payments.',
    'teacher_exists': 'They are already a teacher here.',
    'cannot_add_staff': 'You may register people who are already staff. Adding new staff needs more permission.',
    'invite_expired': 'The invitation has expired.',
    'not_invited': 'There is no invitation to answer.',
    'name_required': 'Nobody has this number yet: enter their name.',
    'phone_invalid': 'The phone number is not valid.',
    'phone_is_guardian': 'That number belongs to one of the student\'s guardians. Guardians use their own view; the student needs a number of their own.',
    'identifier_taken': 'Another student here already has that number.',
    'identifier_not_numeric': 'This curriculum\'s number is a whole number.',
    'no_identifier': 'This class\'s curriculum does not ask for its own number.',
    'format_not_yet': 'That paper only starts in a later term of the year.',
    'format_not_in_subject': 'That paper belongs to another subject.',
    'papers_exists': 'This exam already has that paper.',
    'number_taken': 'That admission number is taken.',
    'phone_in_use': 'Another student here already signs in with that number.',
    'phone_is_student': 'That number is a student\'s own sign-in. Use the guardian\'s number.',
    'no_account': 'This student has no sign-in.',
    'send_too_soon': 'This invoice went out less than 6 hours ago.',
    'days_invalid': 'Pick at least one day.',
    'limit_target': 'A rule is for one teacher or one subject.',
    'subject_not_in_grade': 'That subject is not taught in that grade.',
    'mode_invalid': 'A rule is either never or only at those times.',
    'periods_invalid': 'Pick lessons from the bell times, or the whole day.',
    'limit_broken': 'A lesson falls at a time a rule does not allow.',
    'over_daily_load': 'A teacher would have more lessons in a day than the school allows.',
    'over_daily_lessons': 'A class would have more lessons in a day than the school allows.',
    'days_without_base': 'Short-day bell times need the full bell times they stand in for.',
    'day_taken': 'Another short version of these bell times already covers that day.',
    'base_is_variant': 'A class follows the full bell times, not a short version.',
    'not_a_variant': 'These are full bell times, not a short version.',
    'wrong_schedule': 'On a short day, lessons must use the short bell times.',
    'day_in_use': 'A timetable still has lessons on that day. Move them first.',
    'not_a_teaching_day': 'The school does not teach on that day.',
    'score_invalid': 'The score is more than the marks for this work.',
    'not_a_teacher': 'Register them as a teacher first.',
  };
  final k = known[code];
  if (k != null && (message.isEmpty || code == 'forbidden')) return k;
  if (message.isNotEmpty) return sentence(message);
  if (code.endsWith('_exists')) return 'Something with the same name or number is already there. It may have been added from another device.';
  if (code.endsWith('_not_found')) return 'What this change refers to is no longer there.';
  if (code.isEmpty) return 'The school refused this change.';
  return sentence(code.replaceAll('_', ' '));
}

/// Finance refusals in plain sentences (the school's own sentence is used when it sent one).
const financeReasons = {
  'own_request': 'Someone other than the person who asked must do this step.',
  'approver_releases': 'The person who approved cannot also release the funds.',
  'approver_pays': 'The person who approved cannot also pay.',
  'own_run': 'Someone else must approve the run you made.',
  'own_salary': 'You are paid in this run, so someone else must do this step.',
  'already_released': 'The funds were already released.',
  'already_closed': 'This month or term is already closed.',
  'already_reversed': 'This expense was already reversed.',
  'is_reversal': 'A reversal cannot be reversed. Add the expense again.',
  'period_closed': 'This month is closed. Reopen it first.',
  'purchase_closed': 'This request is closed.',
  'wrong_state': 'This is not at that step now. Someone may have changed it.',
  'goods_arrived': 'Goods have arrived, so the funds cannot be taken back. Record the difference when you close the request.',
  'no_lines': 'Add at least one line first.',
  'no_expense': 'No money was paid out for this request.',
  'nobody_to_pay': 'Set pay for at least one active staff member first.',
  'net_not_positive': 'A payslip must pay more than zero. Check the deductions.',
  'month_has_run': 'This month already has a salary run.',
  'month_future': 'That month has not started.',
  'month_invalid': 'Pick a real month.',
  'day_future': 'The date is in the future.',
  'day_invalid': 'Pick a real date.',
  'method_invalid': 'Pick how it was paid.',
  'term_required': 'Pick the term.',
  'note_required': 'Say why it is closed short or at another price.',
  'over_delivery': 'That is more than was bought.',
  'reference_used': 'This reference was already used.',
  'in_use': 'It has been used, so it cannot be removed.',
  'not_closed': 'This period is not closed.',
  'builtin': 'The built-in categories cannot be changed.',
  'receipt_exists': 'This expense already has a receipt.',
  'kind_invalid': 'Only food, medicine and books link to a record.',
  'already_received': 'Some of it has arrived, so the link cannot change.',
  'below_third': 'That would leave less than a third of the month\'s pay.',
  'more_than_left': 'That is more than is left of the advance.',
  'over_limit': 'That is more than the school allows to be outstanding at a time.',
  'open_request': 'You already have a request that is not finished.',
  'no_pay': 'Pay has not been set for this person yet.',
  'not_staff': 'Only staff who work here can ask for an advance.',
  'run_closed': 'The pay for that month is already approved, so this cannot change.',
  'not_in_run': 'This person is not paid in this run.',
  'not_recovering': 'This advance is not being taken back from this person in this run.',
  'recovering': 'Part of this advance is being taken back from pay, so its payment cannot be reversed.',
  'deductions_too_big': 'The deductions are as much as the pay. Check the amounts.',
  'users_required': 'Choose at least one person.',
  'left': 'This person no longer works here.',
  'amount_too_high': 'The amount can be lowered, not raised.',
  'months_invalid': 'The months to repay are outside what the school allows.',
  'not_yours': 'You can do this only for your own request.',
  'month_mismatch': 'The charge is for a different month than the run.',
  // loans and payouts
  'same_person': 'Someone other than the person who did the step before must do this one.',
  'own_payout': 'Nobody pays themselves: someone else must do this step.',
  'number_new': 'This phone number was changed in the last 7 days, or is not the one shown when the payment was prepared. Finance must confirm it before money is sent.',
  'paused': 'Sending is paused. An owner can resume it in Finance settings.',
  'mpesa_off': 'M-Pesa payouts are not switched on. An owner switches them on in Finance settings.',
  'no_channel': 'The payout account is not set up yet.',
  'day_limit': 'This would pass the most the owner allows to be sent in a day.',
  'person_day_limit': 'M-Pesa lets one person receive only so much in a day.',
  'low_balance': 'The payout account does not have enough money for this.',
  'no_number': 'This person has no verified phone number to pay.',
  'number_not_kenyan': 'M-Pesa pays Kenyan numbers (+254).',
  'not_approved': 'It still needs approval, or it is already on its way.',
  'not_prepared': 'This payment is not waiting for approval.',
  'not_failed': 'Only a payment that failed can be tried again.',
  'already_retried': 'This payment was already tried again.',
  'already_open': 'There is already a payout for this.',
  'payouts_started': 'A payout is already started for this. Finish it, or cancel it, first.',
  'below_minimum': 'M-Pesa pays at least KES 10. Pay this one by hand.',
  'above_maximum': 'M-Pesa pays less than this at a time. Pay this one another way.',
  'terms_required': 'Say the amount each month, or the number of months.',
  'too_long': 'A loan runs for at most 120 months.',
  'month_past': 'The first month cannot be before this month.',
  'nothing_left': 'Nothing is left to pay.',
  'already_skipped': 'This month is already skipped.',
  'not_an_exception': 'This is not an exception.',
  'limit_invalid': 'Type the limit in whole shillings.',
  'limit_whole': 'Limits are in whole shillings.',
  'limit_order': 'One payment cannot be allowed more than a whole day.',
  'not_mpesa': 'This one is paid by hand, so it is recorded, not sent.',
  'not_manual': 'This one is sent through M-Pesa.',
  'not_unknown': 'Only a payment that needs checking is settled by hand.',
  'receipt_required': 'Type the M-Pesa receipt number (letters and digits).',
  'changed': 'Something changed since the code was sent. Start again.',
  'ai_money_locked': 'Claude can read money matters but cannot change them.',
  'ref_required': 'Say what this payout is for.',
  'run_required': 'Say which salary run this payout is for.',
  'not_the_same': 'This does not match the payment it replaces.',
  'cannot_cancel': 'It is already on its way, so it can no longer be cancelled.',
  'nothing_to_check': 'There is nothing to check.',
  'channel_not_found': 'This is not a payout account.',
  'not_paid': 'Only a payment that was paid can be reversed.',
  'resolved': 'This was already resolved.',
  'run_not_approved': 'The run must be approved before anyone is paid.',
  'too_many': 'Send fewer at a time.',
  'nothing_chosen': 'Choose who to pay.',
};
