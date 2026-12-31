// Who is signed in, their account and their schools. Starts from the files on the device, so
// nothing waits on the network; refreshes from the System API when online.

import 'dart:async';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons, Group, BackSquare;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';
import 'data/catalogue.dart';
import 'data/past.dart';
import 'data/user_store.dart';
import 'env.dart';
import 'sync/school.dart';
import 'ui/device_notify.dart';

enum Status { signedOut, ready }

late final Session session;

class Session extends ChangeNotifier {
  Session._(this.tokens, this.dir, this.user);

  static Future<Session> open(TokenStore tokens) async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/eduxal');
    await dir.create(recursive: true);
    final s = Session._(tokens, dir.path, UserStore.open(dir.path));
    tokens.addListener(s._onTokens);
    s._onTokens();
    return s;
  }

  final TokenStore tokens;
  final String dir;
  final UserStore user;
  final Map<String, SchoolSync> _schools = {};
  String? _loadedFor;

  /// True while the last call to the System API failed to connect.
  bool offline = false;

  /// The server speaks a newer protocol than this app: nothing more may sync until it is updated.
  bool updateRequired = false;

  Status get status => tokens.value == null ? Status.signedOut : Status.ready;

  Json get account => user.getJson('account') ?? const {};
  String get myId => account.str('id');

  void _onTokens() {
    final t = tokens.value;
    if (t == null) {
      _loadedFor = null;
      notifyListeners();
      return;
    }
    for (final g in _ghosts.values) {
      g.close();
    }
    _ghosts.clear();
    if (t.session != _loadedFor) {
      _loadedFor = t.session;
      refresh();
    }
    notifyListeners();
  }

  Timer? _again;
  int _retryIn = 10;

  /// Invitations accepted while offline (home.dart marks them `accept:<school>`): sent now.
  Future<void> _sendQueuedAccepts() async {
    for (final s in user.schools()) {
      final id = s['id'] as String;
      if (s['membership'] != 0 || user.get('accept:$id') == null) continue;
      try {
        await api.accept(id);
        user.setMembership(id, 1);
      } on ApiError {
        // no longer pending (withdrawn or already answered): forget it; the list says the rest
      }
      user.put('accept:$id', null);
    }
  }

  /// Account and memberships from the System API; keeps the cached copies when offline.
  Future<void> refresh() async {
    if (demoMode) {
      offline = true;
      notifyListeners();
      return;
    }
    try {
      final r = await Future.wait([api.account(), api.memberships()]);
      user.putJson('account', r[0] as Json);
      final gone = user.setSchools(r[1] as List<Json>);
      for (final g in gone) {
        await dropSchool(g);
      }
      offline = false;
      _retryIn = 10;
      await _sendQueuedAccepts();
      // a newer protocol than this app speaks: block with "update required" (unsent work is kept)
      try {
        final v = await api.serverProtocol();
        final mine = Catalogue.current?.version ?? v;
        updateRequired = v != mine;
      } catch (_) {}
    } catch (e) {
      offline = e is! ApiError;
      if (e is ApiError && e.status == 401) await tokens.set(null);
    }
    // offline: try again later (10 s, doubling to 2 min), so the account, new invites and
    // invitations accepted offline go through without the user doing anything
    _again?.cancel();
    if (offline && tokens.value != null && !demoMode) {
      _again = Timer(Duration(seconds: _retryIn), refresh);
      _retryIn = (_retryIn * 2).clamp(10, 120);
    }
    for (final s in user.schools()) {
      if (s['membership'] == 1 && !updateRequired) school(s['id'] as String).connect();
    }
    notifyListeners();
  }

  /// A network came up or the app came back: try the System API and every school now.
  void netBack() {
    if (tokens.value == null || demoMode) return;
    _retryIn = 10;
    if (offline) {
      _again?.cancel();
      unawaited(refresh());
    }
    for (final s in _schools.values) {
      s.syncNow();
    }
  }

  /// The sync engine for one school (opened on first use). Signed out, screens that are still
  /// closing get an empty stand-in, so a wiped school file is not created again.
  SchoolSync school(String id) {
    if (tokens.value == null && !demoMode) return _ghosts.putIfAbsent(id, () => SchoolSync.memory(id, tokens, user));
    return _schools.putIfAbsent(
      id,
      () => SchoolSync.open(id, dir, tokens, user)
        ..onTokenExpired = api.c.refresh
        ..onTransfers = _notePast
        ..onLive = DeviceNotify.changed,
    );
  }

  final Map<String, SchoolSync> _ghosts = {};

  /// A child of the user's is leaving: keep a note and a copy of their records on this device
  /// while the old school still lets the user read them.
  void _notePast(SchoolSync s) {
    for (final t in notePast(s, user)) {
      unawaited(pastPackage(dir, user, t));
    }
  }

  Iterable<SchoolSync> get openSchools => _schools.values;

  int get waiting => _schools.values.fold(0, (n, s) => n + s.waiting);

  Future<void> dropSchool(String id) async {
    final s = _schools.remove(id);
    await s?.close();
    await SchoolSync.deleteFiles(id, dir);
    // the photos and files that were waiting for this school go with it
    user.put('files:$id', null);
    // and the papers made for it, and the questions with their answers kept for it
    for (final d in ['files/$id', 'photos/$id', 'papers/$id', 'content/$id']) {
      try {
        final f = Directory('$dir/$d');
        if (await f.exists()) await f.delete(recursive: true);
      } catch (_) {}
    }
  }

  void setAccount(Json a) {
    user.putJson('account', {...account, ...a});
    notifyListeners();
  }

  /// Sends what is waiting (best effort, a few seconds), then ends the session and wipes the device.
  Future<void> signOut() async {
    await Future.wait(_schools.values.map((s) => s.flush(const Duration(seconds: 8))));
    try {
      await api.logout();
    } catch (_) {}
    final ids = {..._schools.keys, for (final s in user.schools()) s['id'] as String};
    // leave the school screens first, so nothing opens a school file again while it is wiped
    await tokens.set(null);
    await SchedulerBinding.instance.endOfFrame;
    for (final id in ids) {
      await dropSchool(id);
    }
    user.clear();
    await wipePast(dir);
    for (final d in ['files', 'photos']) {
      try {
        final f = Directory('$dir/$d');
        if (await f.exists()) await f.delete(recursive: true);
      } catch (_) {}
    }
    try {
      final scans = Directory('$dir/scans');
      if (await scans.exists()) await scans.delete(recursive: true);
    } catch (_) {}
    notifyListeners();
  }
}

/// The device as the API records it on the session: platform 0 android, 1 ios, 2 other, 3 windows.
Json deviceInfo() {
  if (kIsWeb) return {'name': 'Eduxal (web)', 'platform': 2};
  final (name, platform) = Platform.isAndroid
      ? ('Android', 0)
      : Platform.isIOS
      ? ('iPhone', 1)
      : Platform.isWindows
      ? ('Windows', 3)
      : Platform.isMacOS
      ? ('Mac', 2)
      : ('Linux', 2);
  return {'name': 'Eduxal on $name', 'platform': platform};
}
