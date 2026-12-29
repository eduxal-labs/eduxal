// Papers the app prints, scanned into a real school engine on localhost: the choice of questions pinned and synced (the first pin stands),
// a paper with all its pages and one with a page missing (the app's own PDFs, the second with its last page taken out), what the
// student's row says about each, Mark, and a compact paper that is not a thing to scan. Needs the engine on localhost:8790, see README.md.
//   flutter test --dart-define=SYNC=ws://localhost:8790 test_e2e/papers_e2e_test.dart

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_core/eduxal_core.dart' show ApiClient;
import 'package:eduxal_school/api.dart';
import 'package:eduxal_school/content/compose.dart';
import 'package:eduxal_school/content/demo_content.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/content/paper_state.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/catalogue.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/data/schema.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/testing/accuracy.dart' show dropLastPage;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_e2e_test.dart' show Device, adminPhone, base, call, randomPhone, signIn, until;

class _Store extends ContentStore {
  _Store() : super('s');
  @override
  Future<Uint8List?> media(String lesson, String media) async => demoMedia(media);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // the real engine on localhost, not the test binding's stand-in
  late String school;
  late Map owner;

  setUpAll(() async {
    expect(base, startsWith('http://localhost'));
    SharedPreferences.setMockInitialValues({});
    final j = jsonDecode(await DefaultAssetBundleLess.catalogue()) as Map<String, dynamic>;
    Catalogue.parse(j);
    Schema.from(j);
    final admin = await signIn(adminPhone, 'Admin Person');
    final a = admin['access'] as String;
    final stamp = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final (_, cur) = await call('POST', '/system/curriculums', token: a, json: {'name': 'Papers $stamp', 'description': 'test'});
    final (_, g) = await call('POST', '/system/curriculums/${cur['id']}/grades', token: a, json: {'name': 'Grade 7'});
    await call('POST', '/system/grades/${g['id']}/subjects', token: a, json: {'name': 'Mathematics'});
    final ownerPhone = randomPhone();
    final (s, sch) = await call('POST', '/system/schools', token: a, json: {'name': 'Papers Test School', 'slug': 'papers-$stamp', 'country': 'KE', 'owner': {'phone': ownerPhone, 'name': 'Olive Owner'}});
    expect(s, 201, reason: '$sch');
    school = sch['id'] as String;
    await call('PUT', '/system/schools/$school/curriculums/${cur['id']}', token: a);
    owner = await signIn(ownerPhone, 'Olive Owner');
  });

  test('pinned questions sync, a whole paper is read, a paper with a page missing says so, compact papers are not scanned', () async {
    final d = await Device.make(school, owner);
    d.sync.connect();
    await d.live();
    final now = DateTime.now().millisecondsSinceEpoch;
    final term = newId();
    d.sync.act('terms', 'create', TermsCreate(id: term, year: Int64(2031), number: Int64(1), name: 'Term 1 2031', starts: Int64(1924992000000), ends: Int64(1932000000000)), what: 'Term');
    final grade = d.sync.db.value('SELECT id FROM grades LIMIT 1') as List<int>;
    final sub = d.sync.db.first('SELECT id, grade FROM subjects LIMIT 1')!;
    final stream = newId(), exam = newId(), paper = newId(), one = newId(), two = newId();
    d.sync.act('streams', 'create', StreamsCreate(id: stream, grade: grade, name: 'Blue', year: Int64(2026)), what: 'Stream');
    for (final (kid, name) in [(one, 'Whole Paper'), (two, 'Missing Page')]) {
      d.sync.act('students', 'admit', StudentsAdmit(id: kid, name: name, number: Int64(0), gender: Int64(0), stream: stream), what: 'Admit');
    }
    d.sync.act('exams', 'create', ExamsCreate(id: exam, name: 'Opener', term: term, starts: Int64(now), ends: Int64(now + 86400000)), what: 'Exam');
    d.sync.act('papers', 'add', PapersAdd(id: paper, exam: exam, grade: sub['grade'] as List<int>, subject: sub['id'] as List<int>, marks: Int64(50)), what: 'Paper');
    d.sync.act('exams', 'schedule', ExamsSchedule(id: exam), what: 'Schedule');
    d.sync.act('exams', 'mark', ExamsMark(id: exam), what: 'Mark');
    await d.settled();
    expect(d.count('changes', 'status = 3'), 0, reason: '${d.sync.db.select('SELECT code, error FROM changes WHERE status = 3')}');

    final item = hexOf(paper);
    final qs = [for (final p in demoTopic('t').questions) PaperQuestion(p.id, p.version, p.lesson, Question.of(demoVersion('questions', p.id)))];
    StudentPaper of(List<int> id, String name) => StudentPaper(student: hexOf(id), name: name, number: '1', klass: '7 Blue', questions: qs);
    final papers = [of(one, 'Whole Paper'), of(two, 'Missing Page')];

    // The choice is pinned by the app and the school keeps the first one only.
    d.sync.act('results', 'pin', ResultsPin(item: paper, picks: [for (final p in papers) ResultsPin_PicksItem(student: bytesOf(p.student), list: jsonEncode([for (final q in p.questions) [q.id, q.version, q.lesson]]))]), what: 'Pin');
    await d.settled();
    d.sync.act('results', 'pin', ResultsPin(item: paper, picks: [ResultsPin_PicksItem(student: one, list: jsonEncode([[qs.first.id, qs.first.version]]))]), what: 'Pin again');
    await d.settled();
    expect(d.count('changes', 'status = 3'), 0, reason: '${d.sync.db.select('SELECT code, error FROM changes WHERE status = 3')}');
    final other = await Device.make(school, owner);
    other.sync.connect();
    await other.live();
    expect(other.count('picks', 'item = ?', [paper]), 2, reason: 'the pins reach another device');
    expect((jsonDecode(other.sync.db.value('SELECT list FROM picks WHERE student = ? AND item = ?', [one, paper]) as String) as List).length, qs.length, reason: 'the first pin stands');
    await other.sync.close();

    // A paper with all its pages, and one with its last page missing, in one file.
    final info = PaperInfo(school: 'Papers Test School', title: 'Opener', subject: 'Mathematics', item: item);
    final pages = [for (final p in papers) await buildPapers(info, [p], _Store())];
    final all = await buildPapers(info, papers, _Store());
    final client = SchoolApi(ApiClient(base: base, tokens: d.tokens));
    await client.putScan(school, hexOf(newId()), dropLastPage(all), 'application/pdf', item: item);
    await until(() => d.count('sheets', 'item = ? AND student IS NOT NULL', [paper]) >= 1 && d.count('sheets', 'item = ? AND status = 0', [paper]) == 0, what: 'the pages are read', seconds: 60);
    List<Map<String, Object?>> rows(List<int> kid) => [for (final r in d.sync.db.select('SELECT * FROM sheets WHERE item = ? AND student = ?', [paper, kid])) {...r}];
    final whole = paperState(rows(one)), half = paperState(rows(two));
    expect(whole.complete, isTrue, reason: 'every page of the first student is here: ${rows(one).length} pages');
    expect(half.complete, isFalse);
    expect(half.message, matches(RegExp(r'^Page \d of \d is missing$')));
    expect(RegExp(r'\d+').allMatches(pages.isEmpty ? '' : half.message!).last.group(0), '${half.of}');

    // Mark: the school accepts it, and the paper with a page missing is still not marked.
    d.sync.act('results', 'mark', ResultsMark(item: paper), what: 'Mark');
    await d.settled();
    expect(d.count('changes', 'status = 3'), 0, reason: '${d.sync.db.select('SELECT code, error FROM changes WHERE status = 3')}');
    expect(d.count('answers', 'item = ? AND student = ?', [paper, two]), 0);

    // A compact paper has no answer spaces: its pages come back as pages of a compact paper, not as anyone's paper.
    final compact = await buildPapers(info, [papers.first], _Store(), space: false);
    await client.putScan(school, hexOf(newId()), compact, 'application/pdf', item: item);
    await until(() => d.count('sheets', 'item = ? AND problem = 10', [paper]) >= 1, what: 'the compact page is told apart', seconds: 60);
    expect(d.count('sheets', 'item = ? AND problem = 10 AND student IS NULL', [paper]), greaterThanOrEqualTo(1));
    await d.sync.close();
  }, timeout: const Timeout(Duration(minutes: 4)));
}

/// The catalogue the app ships, read from the file (tests run in apps/school).
class DefaultAssetBundleLess {
  static Future<String> catalogue() async => (await Future.value(File('assets/catalogue.json'))).readAsString();
}
