// The Console's offline store and change signal, against a fake System server.
// Requests are counted: that is the quota this feature saves (numbers are in README "Offline and live changes").

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart';
import 'package:eduxal_staff/api.dart';
import 'package:eduxal_staff/offline/offline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const server = 'https://api.test';
const sid = 'aaaaaaaaaaaaaaaaaaaaaaaa', other = 'bbbbbbbbbbbbbbbbbbbbbbbb', pid = 'cccccccccccccccccccccccc';

String jwt(String user) {
  String b(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${b({'alg': 'none'})}.${b({'sub': user, 'sid': 'dddddddddddddddddddddddd'})}.sig';
}

class FakeSystem {
  final log = <String>[];
  bool down = false;
  bool noSignals = false;
  int version = 1;
  http.Client get client => MockClient((req) async {
    if (down) throw const SocketException('offline');
    final key = '${req.method} ${req.url.path}${req.url.query.isEmpty ? '' : '?${req.url.query}'}';
    log.add(key);
    if (noSignals && req.url.path.startsWith('/system/signals')) return http.Response('{"error":"not_found"}', 404);
    Map body;
    switch (req.url.path) {
      case '/system/me':
        body = {'roles': [], 'can': {'schools': {'list': []}}};
      case '/account':
        body = {'id': 'u', 'name': 'Someone', 'staff': {'title': 'x'}};
      case '/system/counts':
        body = {'schools': version};
      case '/system/schools':
        body = {'items': [{'id': sid, 'name': 'School v$version'}, {'id': other, 'name': 'Other'}], 'next': null};
      case '/system/schools/$sid':
        body = {'id': sid, 'name': 'School v$version'};
      case '/system/staff':
        body = {'items': [{'id': pid, 'name': 'Pat'}]};
      case '/system/staff/$pid':
        body = {'id': pid, 'name': 'Pat'};
      case '/system/curriculums':
        body = {'items': [{'id': 'eeeeeeeeeeeeeeeeeeeeeeee', 'name': 'CBC'}]};
      case '/system/lessons/ffffffffffffffffffffffff':
        body = {'id': 'f', 'title': 'Fractions'};
      case '/system/signals/ticket':
        body = {'ticket': 't', 'kinds': ['schools'], 'path': '/signals/ws'};
      case '/':
        body = {'ok': true};
      default:
        body = {};
    }
    if (req.method != 'GET' && req.url.path.contains('/schools')) version++;
    return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
  });
}

class FakeLink implements SignalLink {
  final _c = StreamController<String>();
  final sent = <String>[];
  @override
  Stream<String> get messages => _c.stream;
  @override
  void send(String s) => sent.add(s);
  @override
  Future<void> close() async => _c.close();
  void push(Map m) => _c.add(jsonEncode(m));
}

Future<(StaffApi, Offline, FakeSystem, FakeLink)> boot(Directory dir, {String user = 'u1', bool cache = true, Future<SignalLink> Function(Uri)? dial}) async {
  storeRoot = () async => dir;
  final fake = FakeSystem();
  SharedPreferences.setMockInitialValues({});
  final tokens = await TokenStore.open('t');
  await tokens.set(Tokens(access: jwt(user), refresh: 'r-SECRET', expires: DateTime.now().millisecondsSinceEpoch + 3600000));
  final a = StaffApi(ApiClient(base: server, tokens: tokens, client: fake.client));
  final link = FakeLink();
  final o = Offline(a.c, server, live: null);
  if (!cache) a.c.cache = null;
  offline = o;
  await ConsoleStore.bind(o.cache, server: server, user: user);
  return (a, o, fake, link);
}

/// The pages' first reads, as the routes of a typical session.
Map<String, Future<void> Function(StaffApi)> get routes => {
  'overview': (a) async {
    await a.account();
    await a.me();
    await a.counts();
  },
  'schools': (a) async => a.schools(),
  'one school': (a) async => a.school(sid),
  'staff': (a) async => a.staff(),
  'one person': (a) async => a.staffMember(pid),
  'curriculum': (a) async => a.curriculums(),
};

Future<int> visit(StaffApi a, FakeSystem f, String route) async {
  final before = f.log.length;
  await routes[route]!(a);
  return f.log.length - before;
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('console_store'));
  tearDown(() async {
    ConsoleStore.release();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('request counts: first visit asks, revisits with no changes ask nothing; without the store every visit asks', () async {
    final (a, o, f, _) = await boot(dir);
    final first = <String, int>{};
    for (final r in routes.keys) {
      first[r] = await visit(a, f, r);
    }
    expect(first, {'overview': 3, 'schools': 1, 'one school': 1, 'staff': 1, 'one person': 1, 'curriculum': 1});
    // Walk the same route again, including going back: no list request at all.
    final again = <String, int>{};
    for (final r in [...routes.keys, 'schools', 'overview']) {
      again[r] = await visit(a, f, r);
    }
    expect(again.values.every((n) => n == 0), true, reason: '$again');
    expect(f.log.where((l) => l.contains('/schools') && !l.contains(sid)).length, 1, reason: 'one list request in total');
    o.cache.wipe();
    // Without the store (before this change): every visit asks again.
    final (b, _, g, _) = await boot(dir, cache: false);
    for (final r in routes.keys) {
      await visit(b, g, r);
    }
    final noStore = <String, int>{};
    final walk = <int>[];
    for (final r in [...routes.keys, 'schools', 'overview']) {
      noStore[r] = await visit(b, g, r);
      walk.add(noStore[r]!);
    }
    expect(noStore, {'overview': 3, 'schools': 1, 'one school': 1, 'staff': 1, 'one person': 1, 'curriculum': 1});
    // ignore: avoid_print
    print('REQUESTS before: ${walk.fold(0, (x, y) => x + y)} for the walk; after: 0 for revisits (first visit ${first.values.fold(0, (x, y) => x + y)})');
  });

  test('opens offline from the store after a restart', () async {
    var (a, o, f, _) = await boot(dir);
    await a.schools();
    await a.me();
    ConsoleStore.release(); // the app closes
    (a, o, f, _) = await boot(dir);
    f.down = true;
    o.cache.ttl = Duration.zero; // the saved answers are old: the app tries the network first
    final r = await a.schools();
    expect((r['items'] as List).length, 2);
    expect((await a.me())['can'], isNotNull);
    expect(a.c.online.value, false, reason: 'the failed request is noticed');
    // Not saved before: an honest error, not an empty page.
    await expectLater(a.staff(), throwsA(anything));
  });

  test('a change signal marks only what it names; the page loads those again', () async {
    final (a, o, f, _) = await boot(dir);
    await a.schools();
    await a.school(sid);
    await a.school(other);
    await a.staff();
    f.log.clear();
    o.live.apply([
      {'ty': 'schools', 'id': sid, 'a': 'edit'},
    ]);
    await a.schools();
    await a.school(sid);
    await a.school(other);
    await a.staff();
    expect(f.log, ['GET /system/schools', 'GET /system/schools/$sid'], reason: 'the list and the named school only');
  });

  test('a socket message drives the same, and a gap marks everything stale', () async {
    final link = FakeLink();
    final (a, o, f, _) = await boot(dir);
    final live = Live(a.c, o.cache, dial: (_) async => link, persistSeq: false);
    await live.start();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(live.mode, LiveMode.socket);
    await a.schools();
    await a.staff();
    f.log.clear();
    link.push({'t': 'change', 'seq': 5, 'events': [{'ty': 'staff', 'id': '', 'a': 'add'}]});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await a.schools();
    await a.staff();
    expect(f.log, ['GET /system/staff']);
    expect(live.seq, 5);
    f.log.clear();
    link.push({'t': 'hello', 'seq': 99, 'stale': true, 'events': []});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await a.schools();
    await a.staff();
    expect(f.log.length, 2, reason: 'too far behind: everything is asked again');
    expect(o.cache.ttl, const Duration(hours: 12));
    await live.stop();
  });

  test('access changed: everything saved is dropped and the session is told', () async {
    final (a, o, f, _) = await boot(dir);
    var told = 0;
    final live = Live(a.c, o.cache, dial: (_) async => FakeLink(), onAccess: () async => told++, persistSeq: false);
    await a.schools();
    await a.staff();
    live.apply([
      {'ty': 'access', 'id': '', 'a': 'edit'},
    ]);
    expect(o.cache.count, 0);
    expect(told, 1);
    final db = dir.listSync(recursive: true).whereType<File>().firstWhere((x) => x.path.endsWith('.db'));
    expect(db.existsSync(), true);
    ConsoleStore.release();
    final (_, o2, _, _) = await boot(dir);
    expect(o2.cache.count, 0, reason: 'nothing comes back from disk either');
  });

  test('wiped at sign-out; another account never sees the first one\'s answers; no tokens on disk', () async {
    var (a, o, f, _) = await boot(dir, user: 'u1');
    await a.schools();
    final files = dir.listSync(recursive: true).whereType<File>().toList();
    expect(files.any((x) => x.path.contains('u1.db')), true);
    for (final x in files) {
      final bytes = x.readAsBytesSync();
      expect(latin1.decode(bytes, allowInvalid: true).contains('r-SECRET'), false, reason: 'no refresh token on disk');
      expect(latin1.decode(bytes, allowInvalid: true).contains(jwt('u1')), false, reason: 'no access token on disk');
    }
    // Another account signs in on the same device.
    (a, o, f, _) = await boot(dir, user: 'u2');
    expect(o.cache.count, 0);
    expect(dir.listSync(recursive: true).whereType<File>().any((x) => x.path.contains('u1.db')), false, reason: 'the first account\'s file is gone');
    await a.schools();
    // Sign-out: memory and disk empty.
    await o.bind(null);
    expect(o.cache.count, 0);
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('lessons, questions and media are not saved by default; "Save lessons offline" keeps them; clear and off remove them', () async {
    final (a, o, f, _) = await boot(dir);
    const lesson = '/system/lessons/ffffffffffffffffffffffff';
    await a.c.get(lesson);
    await a.schools();
    expect(o.cache.row(lesson), isNull, reason: 'content is not saved by default');
    expect(o.cache.keys.any((k) => k.contains('lessons')), false);
    await a.c.get(lesson);
    expect(f.log.where((l) => l.endsWith(lesson)).length, 2, reason: 'so it loads again when opened');
    await ConsoleStore.setSaveLessons(o.cache, true);
    await a.c.get(lesson);
    expect(o.cache.row(lesson), isNotNull);
    expect(o.cache.contentBytes, greaterThan(0));
    f.down = true;
    expect((await a.c.get(lesson))['title'], 'Fractions', reason: 'opens offline once saved');
    // Clear removes the lessons but keeps lists.
    o.cache.clearContent();
    expect(o.cache.contentBytes, 0);
    expect(o.cache.row('/system/schools'), isNotNull);
    f.down = false;
    await a.c.get(lesson);
    expect(o.cache.contentBytes, greaterThan(0));
    await ConsoleStore.setSaveLessons(o.cache, false);
    expect(o.cache.contentBytes, 0, reason: 'turning it off removes what was saved');
    ConsoleStore.release();
    final (_, o2, _, _) = await boot(dir);
    expect(o2.cache.saveContent, false);
    expect(o2.cache.keys.any((k) => k.contains('lessons')), false, reason: 'nothing saved came back from disk');
  });

  test('the size limit holds', () async {
    final (_, o, _, _) = await boot(dir);
    o.cache.contentLimit = 2000;
    o.cache.saveContent = true;
    for (var i = 0; i < 10; i++) {
      o.cache.put('/system/lessons/${'a' * 23}$i', body: 'x' * 500);
    }
    expect(o.cache.contentBytes, lessThanOrEqualTo(2000));
  });

  test('writes are refused offline and never queued', () async {
    final (a, o, f, _) = await boot(dir);
    await a.schools();
    f.down = true;
    await expectLater(a.schools(status: 1), throwsA(anything)); // a read that was not saved fails honestly
    expect(a.c.online.value, false);
    f.log.clear();
    f.down = false; // the network is back, but this client has not noticed yet
    Object? err;
    try {
      await a.c.post('/system/schools', {'name': 'x'});
    } catch (e) {
      err = e;
    }
    expect(err, isA<ApiError>());
    expect((err as ApiError).code, 'offline');
    expect(errorText(err), contains('offline'));
    expect(f.log, isEmpty, reason: 'nothing was sent, nothing is queued');
    await expectLater(a.c.delete('/system/schools/$sid'), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'offline')));
    expect(f.log, isEmpty);
    // Back online: the same write goes through.
    expect(await a.c.probe(), true);
    await a.c.post('/system/schools', {'name': 'x'});
    expect(f.log.last, 'POST /system/schools');
  });

  test('an answer that arrives after sign-out is not stored for the next account', () async {
    final (a, o, f, _) = await boot(dir);
    final pending = a.schools();
    await o.bind(null); // signed out while the request is on its way
    await pending;
    expect(o.cache.count, 0);
  });

  test('our own write makes what it touched stale', () async {
    final (a, o, f, _) = await boot(dir);
    await a.schools();
    await a.staff();
    await a.c.patch('/system/schools/$sid', {'name': 'New'});
    f.log.clear();
    await a.schools();
    await a.staff();
    expect(f.log, ['GET /system/schools']);
  });

  test('no signal on the server: the app still works; answers expire after a minute', () async {
    final (a, o, f, _) = await boot(dir);
    f.noSignals = true;
    final live = Live(a.c, o.cache, persistSeq: false, pollStart: const Duration(milliseconds: 10));
    await live.start();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(live.mode, LiveMode.off);
    expect(o.cache.ttl, const Duration(seconds: 60));
    expect(f.log.where((l) => l.contains('/signals/poll')).length, lessThanOrEqualTo(1), reason: 'it gives up politely');
    expect((await a.schools())['items'], isNotNull);
    await live.stop();
  });
}
