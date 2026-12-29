// Staff answer, accept, decline and fix comments from schools, through the app's own api code against a local System
// (wrangler dev on http://localhost:8787 with DEV=1 login codes, admin phone +254700000001). A comment is put into the
// local D1 as a school's Durable Object would do it (migration 0024), and read back through the Console's api.
// Skipped when no local System answers or the services checkout is missing.
//   SYSTEM=http://localhost:8787  SYSTEM_DIR=/home/user/services/system  flutter test test/system_comments_test.dart
import 'dart:io';

import 'package:eduxal_core/eduxal_core.dart' hide Icons;
import 'package:eduxal_staff/api.dart';
import 'package:eduxal_staff/pages/content_doc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final base = Platform.environment['SYSTEM'] ?? 'http://localhost:8787';
final dir = Platform.environment['SYSTEM_DIR'] ?? '/home/user/services/system';
const admin = '+254700000001';

Future<bool> reachable() async {
  try {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    final r = await (await c.getUrl(Uri.parse('$base/public/countries'))).close();
    await r.drain<void>();
    c.close();
    return r.statusCode == 200 && Directory(dir).existsSync();
  } catch (_) {
    return false;
  }
}

Future<void> sql(String command) async {
  final r = await Process.run('npx', ['wrangler', 'd1', 'execute', 'eduxal-system', '--local', '--command', command], workingDirectory: dir);
  if (r.exitCode != 0) fail('wrangler failed: ${r.stdout}${r.stderr}');
}

void main() {
  late bool up;
  late String adminId;

  setUpAll(() async {
    up = await reachable();
    if (!up) return;
    SharedPreferences.setMockInitialValues({});
    final tokens = await TokenStore.open('system.tokens');
    api = StaffApi(ApiClient(base: base, tokens: tokens));
    Json? v;
    for (var tries = 0; v == null && tries < 2; tries++) {
      try {
        final code = (await api.login(admin)).str('code');
        v = await api.verify(admin, code, {'name': 'Console test', 'platform': 2});
      } on ApiError catch (e) {
        if (e.code != 'code_recently_sent') rethrow;
        await Future<void>.delayed(const Duration(seconds: 62));
      }
    }
    await tokens.set(Tokens(access: v!.str('access'), refresh: v.str('refresh'), expires: v.n('expires') ?? DateTime.now().millisecondsSinceEpoch + 600000));
    adminId = v.str('user');
  });

  test('staff answer, accept, decline and fix comments a school sent', () async {
    if (!up) {
      markTestSkipped('no local System at $base');
      return;
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    // The AI content setting reads for any staff.
    final mode = await api.aiContent();
    expect(['review', 'ai', 'direct'], contains(mode.s('mode')));
    expect(mode['can_change'], isTrue);

    // A question in a lesson, and a Test school.
    final cur = await api.createNode('curriculums', null, {'name': 'Comments $stamp'});
    final grade = await api.createNode('grades', (level: 'curriculums', id: cur.str('id')), {'name': 'Grade 7'});
    final subject = await api.createNode('subjects', (level: 'grades', id: grade.str('id')), {'name': 'Mathematics'});
    final topic = await api.createNode('topics', (level: 'subjects', id: subject.str('id')), {'name': 'Fractions'});
    final lesson = await api.createNode('lessons', (level: 'topics', id: topic.str('id')), {'name': 'Adding fractions', 'minutes': 40});
    final doc = QuestionDoc(
      stem: 'What is 1/2 + 1/4? $stamp',
      parts: [
        Part(options: ['1/4', '3/4'], correct: 1, rubric: [Rubric(marks: 1, point: 'B')]),
      ],
    );
    final q = await api.createQuestion(lesson.str('id'), {'kind': 0, 'difficulty': 2, 'content': writeQuestion(doc)});
    final qid = q.str('id'), version = q.str('version');
    final school = await api.registerSchool({
      'name': 'Comments School $stamp',
      'slug': 'comments-$stamp',
      'country': 'KE',
      'kind': 1,
      'test': 1,
      'owner': {'phone': '+2547${(stamp % 100000000).toString().padLeft(8, '0')}', 'name': 'Owner'},
    });
    final sid = school.str('id');

    String row(String id, String text, String reason) =>
        "(randomblob(12), x'$sid', 8, x'$qid', x'$version', 'a', $reason, '$text', x'$adminId', 1, 0, $stamp, $stamp)";
    await sql(
      'INSERT INTO comments (id, school, resource, object, version, part, reason, body, sender, test, state, created, updated) VALUES '
      "${row(qid, 'Option B looks wrong', '0')}, ${row(qid, 'Typing mistake in the stem', '2')}, ${row(qid, 'Too hard for Grade 7', '3')}",
    );

    Future<Json> group() async {
      final r = await api.commentGroups(curriculum: cur.str('id'));
      expect(r, hasLength(1));
      return r.single;
    }

    var g = await group();
    expect(g['kind'], 'question');
    expect(g['id'], qid);
    expect(g['count'], 3);
    expect(g['schools'], 1);
    expect(g['test'], 3, reason: 'sent from a Test school');
    expect((g['states'] as Map)['sent'], 3);
    final all = g.list('comments');
    Json byText(String t) => all.firstWhere((c) => c.str('text').startsWith(t));
    final wrong = byText('Option B').str('id'), typo = byText('Typing').str('id'), hard = byText('Too hard').str('id');
    expect(byText('Option B')['reason'], 'wrong answer');
    expect(byText('Typing')['reason'], 'typing mistake');
    expect(byText('Option B')['test'], isTrue);

    // Filters: by subject, state and Test.
    expect(await api.commentGroups(curriculum: cur.str('id'), subject: subject.str('id'), state: 0, test: 1), hasLength(1));
    expect(await api.commentGroups(curriculum: cur.str('id'), state: 2), isEmpty);
    expect(await api.commentGroups(curriculum: cur.str('id'), test: 0), isEmpty);

    // Answer: a reply alone makes a new comment seen.
    expect((await api.decideComments([wrong], reply: 'Thank you, we are checking.'))['changed'], 1);
    var c = (await group()).list('comments').firstWhere((x) => x.str('id') == wrong);
    expect(c['state'], 'seen');
    expect(c['reply'], 'Thank you, we are checking.');
    expect(c['replied_at'], isNotNull);

    // Accept.
    await api.decideComments([wrong, typo], state: 2);
    g = await group();
    expect((g['states'] as Map)['accepted'], 2);
    expect((await api.commentGroups(curriculum: cur.str('id'), state: 2)), hasLength(1));
    expect((await api.c.get('/system/comments/count', {'resource': 8, 'object': qid}))['open'], 2);

    // Decline needs a reply; with one it is declined and the teacher reads it.
    await expectLater(api.decideComments([hard], state: 4), throwsA(isA<ApiError>().having((e) => e.status, 'status', 400)));
    await api.decideComments([hard], state: 4, reply: 'Grade 7 covers this.');
    c = (await group()).list('comments').firstWhere((x) => x.str('id') == hard);
    expect((c['state'], c['reply']), ('declined', 'Grade 7 covers this.'));

    // Fixed only from accepted.
    await expectLater(api.decideComments([hard], state: 3), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'not_accepted')));
    await api.decideComments([typo], state: 3);
    // Marking the item fixed (the offer after publishing) takes the rest of the accepted ones.
    expect((await api.fixComments(8, qid))['fixed'], 1);
    g = await group();
    expect((g['states'] as Map), {'sent': 0, 'seen': 0, 'accepted': 0, 'fixed': 2, 'declined': 1});
    expect((await api.c.get('/system/comments/count', {'resource': 8, 'object': qid}))['open'], 0);
    // A fixed comment stays fixed.
    await expectLater(api.decideComments([typo], state: 4, reply: 'No'), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'already_fixed')));
  }, timeout: const Timeout(Duration(minutes: 4)));
}
