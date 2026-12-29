// Comments and the school's own questions, app against the real engine, through the app's own code (lib/content/): a teacher
// comments (queued while offline, then sent), staff answer in System and the teacher sees the state and reply; a teacher writes
// an own question with a rubric, uses it in homework and in a paper (and the marking scheme shows the rubric); an online school's
// practice marks an own question with the school's rubric, accepted alternatives and common mistakes. A stand-in for the Gemini
// Decisions API listens on 8797 (so this cannot run beside the engine's own e2e or study tests). See test_e2e/README.md:
//   flutter test --dart-define=SYNC=ws://localhost:8791 --dart-define=API=http://localhost:8791 test_e2e/content_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' show ApiClient, TokenStore, Tokens;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/content/comments.dart';
import 'package:eduxal_school/content/compose.dart';
import 'package:eduxal_school/content/own_questions.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/content/question_list.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/access.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/env.dart';
import 'package:eduxal_school/online/practice.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/session.dart';
import 'package:eduxal_school/sync/school.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/ui/today_items.dart' show computeToday;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:protobuf/protobuf.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show Device, adminPhone, base, call, randomPhone, signIn, until;

Future<String?> send(Device d, String table, String action, GeneratedMessage args) async {
  d.sync.act(table, action, args, what: '$table.$action');
  await d.settled();
  final row = d.sync.db.first('SELECT status, code FROM changes ORDER BY rowid DESC LIMIT 1');
  return row!['status'] == 3 ? (row['code'] as String? ?? 'refused') : null;
}

Future<void> ok(Device d, String table, String action, GeneratedMessage args) async => expect(await send(d, table, action, args), isNull, reason: '$table.$action should apply');

SchoolCtx ctxOf(Device d, String name, {bool online = false}) {
  final me = hexOf(d.sync.db.value('SELECT id FROM users WHERE name = ?', [name]));
  final a = Access.compute(d.sync.db, me, Catalogue.current!, d.sync.ready, online);
  return SchoolCtx(id: d.school, name: name, sync: d.sync, access: a, currency: 'KES', openSection: (_) {});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // the test binding blocks real connections

  late String admin, school, topic, lesson, question, questionVersion, maths, stream;
  late Device owner, tom;
  late SchoolCtx tomCtx, ownerCtx;
  late HttpServer gemini;
  late TokenStore appTokens;
  final asked = <Map>[];
  final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
  Future<Map> post(String path, Map body) async => (await call('POST', path, token: admin, json: body)).$2 as Map;

  setUpAll(() async {
    expect(syncBase, startsWith('ws://localhost'), reason: 'run with --dart-define=SYNC=ws://localhost:8791');
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final dir = await Directory.systemTemp.createTemp('e2e_content');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    final j = jsonDecode(File('assets/catalogue.json').readAsStringSync()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);

    gemini = await HttpServer.bind('localhost', 8797);
    gemini.listen((r) async {
      final raw = await utf8.decodeStream(r);
      r.response.headers.contentType = ContentType.json;
      if (raw.startsWith('grant_type=')) {
        r.response.write(jsonEncode({'access_token': 'test-token', 'expires_in': 3600}));
        await r.response.close();
        return;
      }
      final body = jsonDecode(raw) as Map;
      asked.add(body);
      r.response.write(jsonEncode({
        'answers': {
          for (final e in (body['questions'] as Map).entries) e.key: e.value['type'] == 'score' ? {'score': (e.value['criteria'] as List).length - 1} : {'noul': '${e.key}'.endsWith('blank') ? 0.02 : 0.97},
        },
      }));
      await r.response.close();
    });

    admin = (await signIn(adminPhone, 'Admin Person'))['access'] as String;
    final cur = (await post('/system/curriculums', {'name': 'Content $stamp', 'description': 'test'}))['id'];
    final grade = (await post('/system/curriculums/$cur/grades', {'name': 'Grade 7'}))['id'];
    maths = (await post('/system/grades/$grade/subjects', {'name': 'Mathematics'}))['id'] as String;
    topic = (await post('/system/subjects/$maths/topics', {'name': 'Fractions'}))['id'] as String;
    lesson = (await post('/system/topics/$topic/lessons', {'name': 'Adding fractions', 'minutes': 40}))['id'] as String;
    final v = await post('/system/lessons/$lesson/versions', {'content': {'title': 'Adding fractions', 'objectives': ['know'], 'blocks': [{'type': 'text', 'text': 'Add the tops.'}]}});
    await post('/system/lessons/$lesson/publish', {'version': v['version']});
    final q = await post('/system/lessons/$lesson/questions', {'kind': 2, 'difficulty': 2, 'content': {'stem': 'Platform question', 'parts': [{'marks': 2, 'answer': 'x', 'rubric': [{'marks': 2, 'point': 'x'}]}]}});
    await post('/system/questions/${q['id']}/publish', {'version': q['version']});
    question = q['id'] as String;
    questionVersion = q['version'] as String;

    final ownerPhone = randomPhone();
    final s = await post('/system/schools', {'name': 'Content School', 'slug': 'dart-content-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    school = s['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/$cur', token: admin);
    owner = await Device.make(school, await signIn(ownerPhone, 'Olive Owner'));
    owner.sync.connect();
    await owner.live();
    final grades = owner.sync.db.value('SELECT id FROM grades') as List<int>;
    final term = newId();
    stream = hexOf(newId());
    await ok(owner, 'terms', 'create', TermsCreate(id: term, year: Int64(DateTime.now().year), number: Int64(1), name: 'Term 1', starts: Int64(DateTime.now().millisecondsSinceEpoch - 30 * 86400000), ends: Int64(DateTime.now().millisecondsSinceEpoch + 60 * 86400000)));
    await ok(owner, 'streams', 'create', StreamsCreate(id: bytesOf(stream), grade: grades, name: 'Blue', year: Int64(DateTime.now().year)));
    final tomPhone = randomPhone();
    await ok(owner, 'staff', 'add', StaffAdd(phone: tomPhone, name: 'Tom Teacher', title: 'Teacher', teacher: true));
    final t = await signIn(tomPhone, 'Tom Teacher');
    await call('POST', '/schools/$school/memberships/accept', token: t['access'] as String);
    tom = await Device.make(school, t);
    tom.sync.connect();
    await tom.live();
    final tomId = owner.sync.db.value('SELECT id FROM users WHERE name = ?', ['Tom Teacher']) as List<int>;
    await ok(owner, 'allocations', 'allocate', AllocationsAllocate(id: newId(), stream: bytesOf(stream), subject: bytesOf(maths), teacher: tomId, weekly: Int64(4), doubles: Int64.ZERO));
    await until(() => tom.count('allocations') == 1, what: 'the allocation on the teacher\'s device');
    // the app's own session, as Tom, so the content store reads from the school
    final tokens = appTokens = await TokenStore.open('content');
    await tokens.set(Tokens(access: t['access'] as String, refresh: (t['refresh'] as String?) ?? '', expires: DateTime.now().millisecondsSinceEpoch + 900000));
    api = SchoolApi(ApiClient(base: base, tokens: tokens));
    session = await Session.open(tokens);
    tomCtx = ctxOf(tom, 'Tom Teacher');
    ownerCtx = ctxOf(owner, 'Olive Owner');
  });

  tearDownAll(() async {
    await tom.sync.close();
    await owner.sync.close();
    await gemini.close(force: true);
  });

  test('a teacher comments while offline; it is queued, then sent, and the sender sees the state and the reply', () async {
    expect(mayComment(tomCtx), isTrue);
    expect(mayComment(ownerCtx), isTrue, reason: 'owners and heads too');
    await tom.sync.close();
    tom = tom.restarted();
    tomCtx = ctxOf(tom, 'Tom Teacher');
    expect(tom.sync.online, isFalse);
    expect(commentProblem(tomCtx, item: question, part: null, body: 'The answer should be 3/4.', reason: 0), isNull);
    sendComment(tomCtx, kind: 1, lesson: lesson, item: question, version: questionVersion, reason: 0, body: 'The answer should be 3/4.');
    expect(tom.count('changes', 'status = 0'), 1, reason: 'queued');
    expect(commentsOn(tomCtx, question).single.stateWords, 'Sent', reason: 'on this device at once');
    expect(commentProblem(tomCtx, item: question, part: null, body: 'Again', reason: 1), contains('already sent'));
    tom.sync.connect();
    await tom.live();
    await tom.settled();
    await until(() => tom.count('comments', 'delivered = 1') == 1, what: 'delivery to System');
    expect(tom.count('changes', 'status = 3'), 0);

    // a colleague (the owner) sees that one exists, not what it says to send twice
    await until(() => commentsOn(ownerCtx, question).isNotEmpty, what: 'the colleague to see it');
    expect(commentsOn(ownerCtx, question).single.sender, isNot(ownerCtx.me));

    // the school refuses a second comment on the same part, in words
    final dupe = await send(tom, 'comments', 'send', CommentsSend(id: newId(), kind: Int64(1), lesson: bytesOf(lesson), item: bytesOf(question), version: bytesOf(questionVersion), reason: Int64(1), body: 'Something else'));
    expect(dupe, 'already_sent');
    expect(plainReason('already_sent', ''), 'A comment about this was already sent.');
    expect(tom.sync.db.first('SELECT error FROM changes WHERE status = 3')!['error'] as String, isNot(contains('_')));

    // System answers; the state and reply follow
    final (_, grouped) = await call('GET', '/system/comments?group=1', token: admin);
    final item = (grouped['items'] as List).firstWhere((i) => i['id'] == question);
    final cid = item['comments'][0]['id'] as String;
    expect(item['comments'][0]['school'], school);
    await call('POST', '/system/comments/decide', token: admin, json: {'ids': [cid], 'state': 1});
    await until(() => commentsOn(tomCtx, question).first.state == 1, what: 'Seen');
    await call('POST', '/system/comments/decide', token: admin, json: {'ids': [cid], 'state': 2, 'reply': 'Thank you, we will change it.'});
    await until(() => commentsOn(tomCtx, question).first.state == 2, what: 'Accepted');
    final c = commentsOn(tomCtx, question).first;
    expect((c.stateWords, c.reply), ('Accepted', 'Thank you, we will change it.'));
    expect(commentsOn(ownerCtx, question).first.stateWords, 'Accepted', reason: 'the colleague sees the state too');
    expect([for (final u in computeToday(tom.sync.db, tomCtx.access).updates) u.title], contains('Your comment on a question was accepted'));
    await call('POST', '/system/comments/fix', token: admin, json: {'resource': 8, 'object': question});
    await until(() => commentsOn(tomCtx, question).first.state == 3, what: 'Fixed');
  });

  test('a teacher writes an own question with a rubric; it is used in homework and a paper, and the scheme shows the rubric', () async {
    final chain = lessonChain(tomCtx, lesson);
    expect(mayAddOwn(tomCtx, chain), isTrue);
    expect(mayChangeOwn(tomCtx, 'edit', chain, tomCtx.me), isTrue, reason: 'the author');
    expect(mayChangeOwn(tomCtx, 'edit', chain, ownerCtx.me), isFalse, reason: 'not someone else\'s');
    final store = ContentStore(school);
    final draft = OwnDraft(
      kind: 2,
      difficulty: 3,
      stem: r'Add $\frac{1}{2}$ and $\frac{1}{4}$.',
      parts: [
        DraftPart(
          text: 'Work it out',
          marks: 3,
          answer: '3/4',
          rubric: [DraftPoint(marks: 1, point: 'common denominator 4'), DraftPoint(marks: 2, point: 'the sum is three quarters', accept: ['0.75'])],
          mistakes: ['adds the tops and the bottoms: 2/6'],
          space: [DraftSpace('lines', lines: 5)],
        ),
      ],
    );
    expect(draft.problems(), isEmpty);
    final refusedBefore = tom.count('changes', 'status = 3');
    final (id, version) = await addOwn(tomCtx, store, lesson: lesson, draft: draft);
    await tom.settled();
    expect(tom.count('changes', 'status = 3'), refusedBefore, reason: 'the school took the question');
    await until(() => tom.count('own_questions', 'id = ?', [bytesOf(id)]) == 1 && tom.sync.db.first('SELECT * FROM own_questions')!['used'] == 0, what: 'the row');
    final row = OwnRow.of(tom.sync.db.first('SELECT * FROM own_questions WHERE id = ?', [bytesOf(id)])!);
    expect((row.marks, row.difficulty, row.kind, row.archived, row.author), (3, 3, 2, false, tomCtx.me));
    // the school has the body: the same call platform questions use gives it whole, with the answer space filled in
    final served = await api.contentVersion(school, 'questions', id, version);
    expect(((served['parts'] as List).single as Map)['rubric'], hasLength(2));
    expect(((served['parts'] as List).single as Map)['mistakes'], ['adds the tops and the bottoms: 2/6']);
    // the topic list has it, labelled School, next to the platform's
    final list = await ContentStore(school).topic(topic);
    expect({for (final q in list.questions) q.id: q.school}, {question: false, id: true});
    expect(questionsOf(tom.sync.db, list, topic).map((q) => q.id), containsAll([question, id]));
    // the owner (a head's rights) may change it, the teacher who is not the author may not
    expect(mayChangeOwn(ownerCtx, 'delete', chain, tomCtx.me), isTrue);

    // homework
    final hw = newId();
    await ok(tom, 'homeworks', 'set', HomeworksSet(id: hw, allocation: tom.sync.db.value('SELECT id FROM allocations') as List<int>, title: 'Fractions homework', marks: Int64(10), items: [HomeworksSet_ItemsItem(item: bytesOf(topic), kind: Int64.ZERO)]));

    // the paper: composed on the device from the topic list, the own question pinned by its version, then told to the school
    final papers = await composePapers(db: tom.sync.db, store: ContentStore(school), item: hexOf(hw), subject: maths, topics: [topic], students: [Pick(hexOf(newId()), 'Amina', '1', '7 Blue')], count: 5);
    final mine = papers.single.questions.firstWhere((q) => q.id == id);
    expect((mine.version, mine.school), (version, true));
    expect(papers.single.questions.map((q) => q.id), containsAll([question, id]));
    useOwn(tomCtx, [for (final q in papers.single.questions) if (q.school) (id: q.id, version: q.version)]);
    await tom.settled();
    await until(() => tom.sync.db.first('SELECT used FROM own_questions WHERE id = ?', [bytesOf(id)])!['used'] != 0, what: 'used');
    expect(await send(tom, 'own_questions', 'delete', OwnQuestionsDelete(id: bytesOf(id))), 'in_use', reason: 'a used question cannot be deleted');
    expect(tom.count('own_questions', 'id = ?', [bytesOf(id)]), 1, reason: 'the refused delete was undone on the device');
    final pdf = await buildScheme(PaperInfo(school: 'Content School', title: 'Fractions homework', subject: 'Mathematics', item: hexOf(hw)), papers, ContentStore(school));
    final dir = Directory.systemTemp.createTempSync('scheme');
    File('${dir.path}/s.pdf').writeAsBytesSync(pdf);
    final text = (await Process.run('pdftotext', ['-layout', '${dir.path}/s.pdf', '-'])).stdout.toString().replaceAll(RegExp(r'\s+'), ' ');
    for (final w in ['common denominator 4', 'the sum is three quarters', 'also accept 0.75', 'Common mistakes (no marks): adds the tops and the bottoms: 2/6', 'School question']) {
      expect(text, contains(w));
    }
    // archive and restore
    await ok(tom, 'own_questions', 'archive', OwnQuestionsArchive(id: bytesOf(id)));
    expect(questionsOf(tom.sync.db, await ContentStore(school).topic(topic), topic).map((q) => q.id), isNot(contains(id)));
    expect(archivedOf(tom.sync.db, topic).map((r) => r.id), [id]);
    await ok(tom, 'own_questions', 'restore', OwnQuestionsRestore(id: bytesOf(id)));
    // an edit is a new version; the old one stays readable
    final changed = OwnDraft.of(await ContentStore(school).questionJson(id, version), kind: 2, difficulty: 3)..stem = 'Add one half and one quarter.';
    final v2 = await editOwn(tomCtx, store, id: id, draft: changed);
    await tom.settled();
    expect((await api.contentVersion(school, 'questions', id, v2))['stem'], 'Add one half and one quarter.');
    expect((await api.contentVersion(school, 'questions', id, version))['stem'], r'Add $\frac{1}{2}$ and $\frac{1}{4}$.');
  });

  test('practice in an online school marks an own question with the school\'s rubric, alternatives and common mistakes', () async {
    final cur = (await post('/system/curriculums', {'name': 'Online $stamp', 'description': 'test'}))['id'];
    final grade = (await post('/system/curriculums/$cur/grades', {'name': 'Grade 7'}))['id'];
    final m2 = (await post('/system/grades/$grade/subjects', {'name': 'Mathematics'}))['id'] as String;
    final t2 = (await post('/system/subjects/$m2/topics', {'name': 'Fractions'}))['id'];
    final l2 = (await post('/system/topics/$t2/lessons', {'name': 'Fractions 1', 'minutes': 40}))['id'] as String;
    final v = await post('/system/lessons/$l2/versions', {'content': {'title': 'Fractions', 'objectives': ['know'], 'blocks': [{'type': 'text', 'text': 'Read.'}]}});
    await post('/system/lessons/$l2/publish', {'version': v['version']});
    final ownerPhone = randomPhone();
    final s = await post('/system/schools', {'name': 'Online Content', 'slug': 'dart-oc-$stamp', 'country': 'KE', 'kind': 1, 'owner': {'phone': ownerPhone, 'name': 'Pam Owner'}});
    final online = s['id'] as String;
    await call('PUT', '/system/schools/$online/curriculums/$cur', token: admin);
    await call('PATCH', '/system/schools/$online', token: admin, json: {'status': 1});
    final o2 = await Device.make(online, await signIn(ownerPhone, 'Pam Owner'));
    o2.sync.connect();
    await o2.live();
    final ctx = ctxOf(o2, 'Pam Owner', online: true);
    final (qid, qver) = await addOwn(
      ctx,
      ContentStore(online),
      lesson: l2,
      draft: OwnDraft(
        kind: 2,
        difficulty: 2,
        stem: 'Write down the sum of one half and one quarter',
        parts: [
          DraftPart(marks: 3, answer: '3/4', rubric: [DraftPoint(marks: 1, point: 'common denominator is 4'), DraftPoint(marks: 2, point: 'adds to three quarters', accept: ['0.75'])], mistakes: ['adds the tops and the bottoms: 2/6']),
        ],
      ),
    );
    await o2.settled();
    expect(o2.count('changes', 'status = 3'), 0);

    final family = await signIn(randomPhone(), 'Mary Mother');
    final (st, r) = await call('POST', '/schools/$online/join', token: family['access'] as String, json: {'name': 'Amina', 'kind': 0, 'gender': 1, 'born': DateTime.now().millisecondsSinceEpoch - 12 * 365 * 86400000});
    expect(st, 201, reason: '$r');
    final kid = r['student'] as String;
    final fam = await Device.make(online, family);
    fam.sync.connect();
    await fam.live();
    await ok(fam, 'enrolments', 'join', EnrolmentsJoin(student: bytesOf(kid), subject: bytesOf(m2), kind: Int64(1)));
    await until(() => tasksOf(fam.sync.db, kid).any((t) => t.status == TaskStatus.open), what: 'the starting test', seconds: 30);
    final task = tasksOf(fam.sync.db, kid).first;
    final reply = repliesOf(fam.sync.db, task.id, kid).single;
    expect((reply.question, reply.version), (qid, qver), reason: 'the school\'s own question, at the version in use');
    expect(fam.count('own_questions'), 0, reason: 'the family\'s device holds no row of the school\'s questions');
    // the family is given the question without its answer, rubric or common mistakes
    final hidden = await call('GET', '/schools/$online/content/questions/$qid/$qver?task=${task.id}', token: family['access'] as String);
    expect(hidden.$1, 200);
    expect(jsonEncode(hidden.$2), isNot(matches(RegExp('three quarters|common denominator|0\\.75|adds the tops|"answer"|"rubric"|"mistakes"'))));
    // a picture of the written answer, handed in, marked by the AI on the school's rubric
    // the app is now the family's: pictures of answers go up under their sign-in
    await appTokens.set(Tokens(access: family['access'] as String, refresh: (family['refresh'] as String?) ?? '', expires: DateTime.now().millisecondsSinceEpoch + 900000));
    final up = AnswerUploads.of(fam.sync);
    await up.add(task.id, qid, Uint8List.fromList(img.encodeJpg(img.Image(width: 80, height: 80)..clear(img.ColorRgb8(250, 250, 250)))));
    up.hand(task.id, 'Hand in');
    await until(() => tasksOf(fam.sync.db, kid).first.status == TaskStatus.marked, what: 'the marks', seconds: 60);
    final lines = [for (final a in asked) (a['input'] as List).first['text'] as String].firstWhere((t) => t.contains('Write down the sum'));
    expect(lines, contains('Marking point 1, 1 mark: common denominator is 4'));
    expect(lines, contains('Marking point 2, 2 marks: adds to three quarters (also accept: 0.75)'));
    expect(lines, contains('Model answer: 3/4'));
    expect(lines, contains('Common mistakes, which earn no marks: adds the tops and the bottoms: 2/6'));
    expect(tasksOf(fam.sync.db, kid).first.score, 3);
    await fam.sync.close();
    await o2.sync.close();
  }, timeout: const Timeout(Duration(minutes: 3)));
}
