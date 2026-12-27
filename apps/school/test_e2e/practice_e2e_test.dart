// Work between lessons, app against the real engine: a starting test answered while offline (tapped
// options and a photographed answer), handed in and marked once the connection is back, and progress
// brought from another school. A stand-in for the Gemini Decisions API listens on 8797, so this cannot
// run beside the engine's own e2e or study tests. See test_e2e/README.md.

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, TokenStore, Tokens;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/online/practice.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/screens/children_data.dart' show kidOf, resultsOf;
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/today_items.dart' show computeToday, Go;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' show MaterialApp, SizedBox;
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show base, adminPhone, call, randomPhone, signIn, until;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // the test binding blocks real connections

  late String school, maths, me, kid;
  late SchoolSync sync;
  late HttpServer gemini;
  final asked = <Map>[];

  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8790');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final dir = await Directory.systemTemp.createTemp('e2e_practice');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);

    gemini = await HttpServer.bind('localhost', 8797);
    gemini.listen((r) async {
      final raw = await utf8.decodeStream(r);
      r.response.headers.contentType = ContentType.json;
      // the engine first signs in to Vertex with a form post (grant_type=…jwt-bearer): hand it a token
      if (raw.startsWith('grant_type=')) {
        r.response.write(jsonEncode({'access_token': 'test-token', 'expires_in': 3600}));
        await r.response.close();
        return;
      }
      final body = jsonDecode(raw) as Map;
      asked.add(body);
      r.response.write(jsonEncode({
        'answers': {
          for (final e in (body['questions'] as Map).entries)
            e.key: e.value['type'] == 'score' ? {'score': (e.value['criteria'] as List).length - 1} : {'noul': '${e.key}'.endsWith('blank') ? 0.02 : 0.97},
        },
      }));
      await r.response.close();
    });

    final a = (await signIn(adminPhone, 'Admin Person'))['access'] as String;
    Future<Map> post(String path, Map body) async => (await call('POST', path, token: a, json: body)).$2 as Map;
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final cur = (await post('/system/curriculums', {'name': 'Practice $stamp', 'description': 'test'}))['id'];
    final grade = (await post('/system/curriculums/$cur/grades', {'name': 'Grade 7'}))['id'];
    maths = (await post('/system/grades/$grade/subjects', {'name': 'Mathematics'}))['id'] as String;
    for (final (name, content) in [
      ('Numbers', {'stem': 'Which?', 'parts': [{'marks': 1, 'options': ['right', 'wrong'], 'answer': 0, 'rubric': [{'marks': 1, 'point': 'the first'}]}]}),
      ('Fractions', {'stem': 'Work it out', 'parts': [{'marks': 2, 'answer': '3/4', 'rubric': [{'marks': 1, 'point': 'method'}, {'marks': 1, 'point': 'answer'}]}]}),
    ]) {
      final topic = (await post('/system/subjects/$maths/topics', {'name': name}))['id'];
      final lesson = (await post('/system/topics/$topic/lessons', {'name': '$name 1', 'minutes': 40}))['id'];
      final v = await post('/system/lessons/$lesson/versions', {'content': {'title': name, 'objectives': ['know'], 'blocks': [{'type': 'text', 'text': 'Read.'}]}});
      await post('/system/lessons/$lesson/publish', {'version': v['version']});
      final q = await post('/system/lessons/$lesson/questions', {'kind': name == 'Numbers' ? 0 : 1, 'difficulty': 3, 'content': content});
      await post('/system/questions/${q['id']}/publish', {'version': q['version']});
    }
    final s = await post('/system/schools', {'name': 'Practice Online', 'slug': 'dart-pr-$stamp', 'country': 'KE', 'kind': 1, 'owner': {'phone': randomPhone(), 'name': 'Olive Owner'}});
    school = s['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/$cur', token: a);
    await call('PATCH', '/system/schools/$school', token: a, json: {'status': 1});

    final t = await signIn(randomPhone(), 'Mary Mother');
    final tokens = await TokenStore.open('practice');
    await tokens.set(Tokens(access: t['access'] as String, refresh: (t['refresh'] as String?) ?? '', expires: DateTime.now().millisecondsSinceEpoch + 900000));
    api = SchoolApi(ApiClient(base: base, tokens: tokens));
    session = await Session.open(tokens);
    session.setAccount(await api.account());
    me = session.myId;
    final (st, r) = await call('POST', '/schools/$school/join', token: t['access'] as String, json: {'name': 'Amina', 'kind': 0, 'gender': 1, 'born': DateTime.now().millisecondsSinceEpoch - 12 * 365 * 86400000});
    expect(st, 201, reason: '$r');
    kid = r['student'] as String;
    sync = session.school(school)..connect();
    await until(() => sync.link == Link.live && !sync.downloading, what: 'ready');
  });

  tearDownAll(() async {
    await sync.close();
    await gemini.close(force: true);
  });

  Task task() => tasksOf(sync.db, kid).first;

  test('taking up revision brings a starting test, on Home too', () async {
    sync.act('enrolments', 'join', EnrolmentsJoin(student: bytesOf(kid), subject: bytesOf(maths), kind: Int64(1)), what: 'join');
    await until(() => tasksOf(sync.db, kid).any((t) => t.status == TaskStatus.open), what: 'the test');
    expect((task().name, task().questions, task().marks, task().subject.name), ('Starting test', 2, 3, 'Mathematics'));
    final a = Access.compute(sync.db, me, Catalogue.current!, sync.ready, true);
    expect(a.can('tasks', 'answer', [(scope: Scope.student, object: kid)]), isTrue);
    expect(computeToday(sync.db, a).needs.where((n) => n.go == Go.task).map((n) => (n.title, n.target)), [('Mathematics starting test', '${task().id}|$kid')]);
    for (final r in repliesOf(sync.db, task().id, kid)) {
      final q = await ContentStore(school).question(r.question, r.version);
      expect(q.parts.single.rubric, isEmpty, reason: 'no answers beforehand');
    }
  });

  test('answered and handed in without a connection, then sent and marked', () async {
    final id = task().id, replies = repliesOf(sync.db, id, kid), tap = replies.firstWhere((r) => r.marks == 1), write = replies.firstWhere((r) => r.marks == 2);
    // the app opened again with no connection
    await sync.close();
    sync = SchoolSync.open(school, session.dir, session.tokens, session.user);
    final up = AnswerUploads.of(sync);
    expect((sync.online, task().id), (false, id));
    sync.act('tasks', 'answer', TasksAnswer(id: bytesOf(id), question: bytesOf(tap.question), picks: [TasksAnswer_PicksItem(part: Int64.ZERO, option: Int64.ZERO)]), what: 'answer');
    final big = img.encodePng(img.Image(width: 2400, height: 1200)..clear(img.ColorRgb8(250, 250, 250)));
    final small = await pictureOf(Uint8List.fromList(big));
    final shape = img.decodeJpg(small)!;
    expect((small[0], small[1], shape.width, shape.height), (0xFF, 0xD8, 1800, 900), reason: 'any picture becomes a JPEG of a sensible size');
    await up.add(id, write.question, small);
    up.hand(id, 'Hand in');
    expect((up.handing(id), task().status), (true, TaskStatus.open), reason: 'waits for its picture');
    sync.connect();
    await until(() => task().status == TaskStatus.marked, what: 'the marks', seconds: 40);
    expect((task().score, task().marks, asked.length), (3, 3, 1));
    expect(((asked.single['input'] as List).last as Map)['data'], base64Encode(small));
    await until(() => up.shots(id).isEmpty, what: 'the local copy to go');
    expect(await api.answerPhoto(school, id, write.question), small);
    final solved = await ContentStore(school).solved(write.question, write.version, id);
    expect((solved.parts.single.answer, solved.parts.single.rubric.length), ('3/4', 2));
    expect(repliesOf(sync.db, id, kid).map((r) => r.score).toSet(), {1, 2});
    expect(resultsOf(sync.db, kidOf(sync.db, kid)!).map((w) => (w.title, w.subject, w.score, w.marks)), [('Starting test', 'Mathematics', 3, 3)]);
  });

  test('practice on demand, and the picture can be taken back', () async {
    sync.act('tasks', 'more', TasksMore(student: bytesOf(kid), subject: bytesOf(maths)), what: 'more');
    await until(() => task().status == TaskStatus.open, what: 'practice');
    final r = repliesOf(sync.db, task().id, kid).first, up = AnswerUploads.of(sync), jpeg = img.encodeJpg(img.Image(width: 40, height: 40));
    await up.add(task().id, r.question, jpeg);
    await until(() => repliesOf(sync.db, task().id, kid).first.photo != null, what: 'the picture to arrive');
    expect(up.shots(task().id)[r.question]!.sent, isTrue);
    await up.remove(task().id, r.question, atSchool: true);
    await until(() => repliesOf(sync.db, task().id, kid).first.photo == null, what: 'it to be gone');
    expect(up.shots(task().id), isEmpty);
  });

  testWidgets('tapping an option on the page answers the question; tapping it again takes it back', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final id = task().id, tap = repliesOf(sync.db, id, kid).firstWhere((r) => r.marks == 1);
    final a = Access.compute(sync.db, me, Catalogue.current!, sync.ready, true);
    final ctx = SchoolCtx(id: school, name: 'Practice Online', sync: sync, access: a, currency: 'KES', openSection: (_) {});
    final at = repliesOf(sync.db, id, kid).indexWhere((r) => r.question == tap.question);
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 30));
      }
    }

    await tester.pumpWidget(MaterialApp(home: School(ctx: ctx, child: TaskPage(student: kid, task: id, at: at))));
    await settle();
    await tester.tap(find.bySemanticsLabel('Question ${at + 1}'));
    await tester.tap(find.text('A'), warnIfMissed: false);
    await settle();
    expect(repliesOf(sync.db, id, kid)[at].picks, [0]);
    await tester.tap(find.text('A'), warnIfMissed: false);
    await settle();
    expect(repliesOf(sync.db, id, kid)[at].picks, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await settle();
  });

  test('progress from another school of the same family', () async {
    const other = '64b0000000000000000000aa';
    final db = session.school(other).db, topics = sync.db.select('SELECT id FROM topics WHERE subject = ? ORDER BY position', [bytesOf(maths)]), there = newId(), stranger = newId();
    final now = DateTime.now().millisecondsSinceEpoch;
    void put(String table, Map<String, Object?> row) => db.execute('INSERT INTO "$table" (${row.keys.map((k) => '"$k"').join(', ')}) VALUES (${row.keys.map((_) => '?').join(', ')})', row.values.toList());
    for (final (i, t) in topics.indexed) {
      put('topics', {'id': t['id'], 'subject': bytesOf(maths), 'name': 'T$i', 'position': i});
    }
    for (final (id, name, mastery) in [(there, ' amina ', 40), (stranger, 'Brian', 90)]) {
      put('students', {'id': id, 'name': name, 'number': mastery, 'gender': 1, 'status': 0, 'created': now, 'updated': now});
      put('guardians', {'student': id, 'user': bytesOf(me), 'kind': 0, 'primary': 1, 'fees': 1, 'pickup': 1, 'created': now, 'updated': now});
      put('progress', {'student': id, 'item': topics.first['id'], 'kind': 0, 'status': 1, 'mastery': mastery, 'updated': now});
    }
    session.user.db.execute('INSERT INTO schools (id, name, membership) VALUES (?, ?, 1)', [other, 'Sunrise']);
    final a = Access.compute(sync.db, me, Catalogue.current!, sync.ready, true);
    final ctx = SchoolCtx(id: school, name: 'Practice Online', sync: sync, access: a, currency: 'KES', openSection: (_) {});
    final found = elsewhere(ctx, kid, maths);
    expect([for (final e in found) for (final r in e.rows) (e.school, r.mastery)], [('Sunrise', 40)], reason: 'the same child only, not a brother');
  });
}
