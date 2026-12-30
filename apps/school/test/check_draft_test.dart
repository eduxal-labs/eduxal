// The draft of a piece of work: the questions are chosen once, written to the school as they change, and checked before they are accepted.
// Same for everyone and different for each student; swap, swap all, keep, undo, a bank too small, the warnings, accepting (also offline), and
// that nothing is saved or printed unless someone asked.
import 'dart:convert';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/pins.dart';
import 'package:eduxal_school/content/print_papers.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart' show ResultsAccept;
import 'package:eduxal_school/screens/classes_data.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/check_page.dart';
import 'package:eduxal_school/work/draft.dart';
import 'package:eduxal_school/work/work_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;

final item = hexOf(cid(70));
const _all = [('assessments', 'list'), ('assessments', 'view'), ('assessments', 'edit'), ('results', 'view'), ('results', 'scan'), ('results', 'score'), ('results', 'accept'), ('results', 'list'), ('results', 'repin'), ('results', 'pin'), ('results', 'pages'), ('results', 'absent'), ('comments', 'send')];
const _v = '6763a1f0a1b2c3d4e5f6aa01';
String qid(int i) => '6763a1f0a1b2c3d4e5f6${(0x100 + i).toRadixString(16).padLeft(4, '0')}';

/// A bank of published questions: (marks, difficulty) for each.
class Bank extends ContentStore {
  Bank(this.items, {this.missing = const {}}) : super('s');
  final List<(int, int)> items;
  final Set<String> missing;
  @override
  Future<TopicContent> topic(String topic) async => TopicContent(const [], [for (final (i, x) in items.indexed) Published(id: qid(i), version: _v, marks: x.$1, difficulty: x.$2)]);
  @override
  Future<Question> question(String id, String version) async {
    if (missing.contains(id)) throw StateError('no network');
    final i = int.parse(id.substring(20), radix: 16) - 0x100;
    return Question.of({
      'stem': 'Question $i',
      'parts': [
        {'text': 'Part', 'marks': items[i].$1, 'answer': 'answer $i', 'rubric': [{'marks': items[i].$1, 'point': 'point $i'}]},
      ],
    });
  }

  @override
  Future<Uint8List?> media(String lesson, String media) async => null;
}

const bank = [(2, 0), (2, 1), (2, 2), (3, 1), (3, 1), (4, 2), (1, 0), (5, 2), (2, 1), (3, 2)];

Future<SchoolCtx> school({bool shared = true, bool accepted = false, int marks = 10, int students = 3, bool online = false}) async {
  final s = await classSchool(role: 'teacher', grants: _all, work: false, girls: students, boys: 0, history: false);
  s.sync.onlineNow.value = online;
  final now = DateTime.now().millisecondsSinceEpoch;
  ins(s.db, 'assessments', {'id': cid(70), 'allocation': cid(40), 'item': cid(31), 'kind': 0, 'title': 'Fractions quiz', 'marks': marks, 'due': now + day, 'created': now, 'updated': now, 'shared': shared ? 1 : 0, if (accepted) 'accepted': now});
  return s;
}

Future<Draft> draftOf(SchoolCtx s, {DraftSettings settings = const DraftSettings(gaps: false)}) async {
  final w = workById(s.db, s.access, item)!;
  final d = Draft(s, w, workSpec(s, item)!, settings: settings);
  await d.load();
  return d;
}

List<List<dynamic>> listOf(SchoolCtx s) => (jsonDecode(s.db.value('SELECT list FROM assessments WHERE id = ?', [cid(70)]) as String) as List).cast<List<dynamic>>();
int total(Draft d, [String key = everyone]) => d.paper(key)!.marks;
List<Map<String, Object?>> queued(SchoolCtx s, String action) => [
  for (final r in s.db.select('SELECT "values", status FROM changes WHERE status IN (0, 1)')) if ((r['values'] as String).contains('"what":') && (r['values'] as String).contains(action)) {...r},
];

void main() {
  setUp(() => contentStoreFor = (_) => Bank(bank));
  tearDown(() => contentStoreFor = ContentStore.new);

  test('a student who stops the subject while the work is a draft is not waited for', () async {
    final s = await school(shared: false);
    s.db.execute('UPDATE subjects SET optional = 1 WHERE id = ?', [cid(30)]);
    for (final i in [0, 1, 2]) {
      ins(s.db, 'takes', {'student': cid(100 + i), 'subject': cid(30), 'created': 1});
    }
    expect((await draftOf(s)).papers.length, 3);
    s.db.execute('DELETE FROM takes WHERE student = ?', [cid(102)]);
    final d = await draftOf(s);
    expect([for (final p in d.papers) p.name], ['Student 1', 'Student 2']);
    for (final p in d.papers) {
      d.accept(only: {p.key});
    }
    expect(d.papers.every((p) => p.accepted), isTrue);
    expect(workById(s.db, s.access, item)!.draft, isFalse, reason: 'ready once those who take it are accepted');
    expect(s.db.count('SELECT count(*) FROM picks WHERE item = ?', [cid(70)]), 3, reason: 'and nothing was taken away');
  });

  group('the same questions for everyone', () {
    test('one list, out of the work\'s marks, written to the school at once', () async {
      final s = await school();
      final d = await draftOf(s);
      expect(d.error, isNull);
      expect(d.papers, hasLength(1));
      expect(total(d), 10, reason: 'the questions add up to the marks of the work');
      expect(listOf(s), hasLength(d.papers.single.entries.length), reason: 'kept on the work, so leaving keeps the draft');
      expect(d.papers.single.warnings, isEmpty);
      final again = await draftOf(s);
      expect([for (final e in again.papers.single.entries) e.id], [for (final e in d.papers.single.entries) e.id], reason: 'opened again: the same questions');
    });

    test('a swap keeps the total marks and puts in a question that is not on the paper', () async {
      final s = await school();
      final d = await draftOf(s);
      final before = [for (final e in d.papers.single.entries) e.id];
      final i = d.papers.single.entries.indexWhere((e) => e.marks == 2 || e.marks == 3);
      expect(i, greaterThanOrEqualTo(0));
      final why = await d.swap(everyone, i);
      expect(why, isNull);
      final after = [for (final e in d.papers.single.entries) e.id];
      expect(after[i], isNot(before[i]));
      expect(after.where(before.contains).length, before.length - 1);
      expect(total(d), 10);
      expect(d.papers.single.entries[i].marks, bank[int.parse(before[i].substring(20), radix: 16) - 0x100].$1);
      expect(listOf(s).map((q) => q[0]).toList(), after, reason: 'written to the work');
      expect(queued(s, 'results').length, greaterThan(0));
    });

    test('a swap goes near the same difficulty, never far', () async {
      expect(chooseSwap(removed: Published(id: 'a', version: 'v', marks: 2, difficulty: 0), pool: [Published(id: 'b', version: 'v', marks: 2, difficulty: 2)], onPaper: {'a'}, refused: {}).why, contains('near this difficulty'));
      expect(chooseSwap(removed: Published(id: 'a', version: 'v', marks: 2, difficulty: 0), pool: [Published(id: 'b', version: 'v', marks: 2, difficulty: 1)], onPaper: {'a'}, refused: {}).to?.id, 'b');
      expect(chooseSwap(removed: Published(id: 'a', version: 'v', marks: 2, difficulty: 1), pool: [Published(id: 'b', version: 'v', marks: 3, difficulty: 1)], onPaper: {'a'}, refused: {}).why, contains('same marks'));
      expect(chooseSwap(removed: Published(id: 'a', version: 'v', marks: 2, difficulty: 1), pool: [Published(id: 'b', version: 'v', marks: 2, difficulty: 1)], onPaper: {'a'}, refused: {'b'}).to, isNull, reason: 'refused for this paper already');
    });

    test('keep a question and swap all leaves it; undo brings the last swap back', () async {
      final s = await school();
      final d = await draftOf(s);
      final first = d.papers.single.entries.first.id;
      d.toggleLock(everyone, 0);
      expect(d.papers.single.locked, {first});
      expect(s.db.value('SELECT locked FROM assessments WHERE id = ?', [cid(70)]), jsonEncode([first]), reason: 'the lock is kept with the work');
      final before = [for (final e in d.papers.single.entries) e.id];
      final say = await d.swapAll(everyone);
      expect(say, isNotEmpty);
      final after = [for (final e in d.papers.single.entries) e.id];
      expect(after.first, first, reason: 'a question that is kept stays');
      expect(total(d), 10);
      expect(d.canUndo, isTrue);
      final last = [for (final e in d.papers.single.entries) e.id];
      expect(await d.undo(), isTrue);
      expect([for (final e in d.papers.single.entries) e.id], isNot(last));
      expect(total(d), 10);
      expect(before, isNotEmpty);
    });

    test('a bank too small says so plainly and changes nothing', () async {
      contentStoreFor = (_) => Bank(const [(5, 1), (5, 1)]);
      final s = await school();
      final d = await draftOf(s);
      expect(total(d), 10);
      final before = [for (final e in d.papers.single.entries) e.id];
      final why = await d.swap(everyone, 0);
      expect(why, isNotNull);
      expect(why, contains('no other question'));
      expect([for (final e in d.papers.single.entries) e.id], before);
      expect(await d.swapAll(everyone), contains('No other questions'));
      expect(d.canUndo, isFalse);
    });

    test('the warnings: short of the marks, few questions in the topic, contents not on this device', () async {
      contentStoreFor = (_) => Bank(const [(2, 1), (3, 1)], missing: {'6763a1f0a1b2c3d4e5f60101'});
      final s = await school(marks: 20);
      final d = await draftOf(s);
      final p = d.papers.single;
      expect(p.warnings.any((w) => w.startsWith('Short of the marks')), isTrue, reason: p.warnings.join('|'));
      expect(d.general.any((g) => g.startsWith('Few questions')), isTrue);
    });

    test('the warning for contents that are not on this device', () async {
      final s = await school();
      final d = await draftOf(s);
      contentStoreFor = (_) => Bank(bank, missing: {d.papers.single.entries.first.id});
      final again = await draftOf(s);
      expect(again.papers.single.entries.first.missing, isTrue);
      expect(again.papers.single.warnings.any((w) => w.contains('not on this device')), isTrue);
    });

    test('a question a student did before is a warning, not a stop', () async {
      final s = await school();
      final d = await draftOf(s);
      ins(s.db, 'answers', {'student': cid(101), 'item': cid(60), 'question': bytesOf(d.papers.single.entries.first.id), 'score': 1, 'marks': 2, 'updated': 1});
      final again = await draftOf(s);
      expect(again.papers.single.warnings.any((w) => w.contains('did one of these before') || w.contains('did some of these before')), isTrue, reason: again.papers.single.warnings.join('|'));
    });

    test('accepting makes the work Ready at once on this device, offline too, and queues one action', () async {
      final s = await school();
      final d = await draftOf(s);
      expect(workById(s.db, s.access, item)!.draft, isTrue);
      d.accept();
      final w = workById(s.db, s.access, item)!;
      expect(w.draft, isFalse);
      expect(w.accepted, isNotNull);
      expect(s.db.count('SELECT count(*) FROM picks WHERE item = ? AND accepted IS NOT NULL', [cid(70)]), 3, reason: 'every student has the one list');
      expect(queued(s, 'accept'), isNotEmpty, reason: 'sent when online');
      final pins = pinsFor(s.db, workSpec(s, item)!, [for (final p in classPicks(s.db, w.stream, w.streamName)) p.student]);
      expect(pins.values.map(pinsJsonOf).toSet(), hasLength(1), reason: 'the same list for every student');
    });

    test('a student who joined after accepting has the same list, with no pick of their own yet', () async {
      final s = await school();
      final d = await draftOf(s);
      d.accept();
      s.db.execute('DELETE FROM picks WHERE student = ?', [cid(102)]);
      final pins = pinsFor(s.db, workSpec(s, item)!, [hexOf(cid(100)), hexOf(cid(102))]);
      expect(pins[hexOf(cid(102))], isNotEmpty);
      expect(pinsJsonOf(pins[hexOf(cid(102))]!), pinsJsonOf(pins[hexOf(cid(100))]!));
    });
  });

  group('different for each student', () {
    test('each has a list of their own, and accepting one at a time makes the work Ready only when all are', () async {
      final s = await school(shared: false);
      final d = await draftOf(s);
      expect(d.papers, hasLength(3));
      expect(s.db.count('SELECT count(*) FROM picks WHERE item = ?', [cid(70)]), 3);
      for (final p in d.papers) {
        expect(p.marks, 10);
      }
      d.accept(only: {hexOf(cid(100))});
      expect(workById(s.db, s.access, item)!.draft, isTrue, reason: 'one of three accepted');
      expect(s.db.count('SELECT count(*) FROM picks WHERE item = ? AND accepted IS NOT NULL', [cid(70)]), 1);
      d.accept(only: {hexOf(cid(101)), hexOf(cid(102))});
      expect(workById(s.db, s.access, item)!.draft, isFalse);
    });

    test('a swap changes one student\'s paper only', () async {
      final s = await school(shared: false);
      final d = await draftOf(s);
      final other = [for (final e in d.papers[1].entries) e.id];
      final mine = [for (final e in d.papers[0].entries) e.id];
      expect(await d.swap(d.papers[0].key, 0), isNull);
      expect([for (final e in d.papers[1].entries) e.id], other);
      expect([for (final e in d.papers[0].entries) e.id], isNot(mine));
      final row = s.db.first('SELECT list FROM picks WHERE student = ? AND item = ?', [bytesOf(d.papers[0].key), cid(70)])!;
      expect(jsonDecode(row['list'] as String).map((q) => q[0]).toList(), [for (final e in d.papers[0].entries) e.id]);
    });

    test('swap all of all papers keeps every paper\'s total', () async {
      final s = await school(shared: false);
      final d = await draftOf(s);
      expect(await d.swapEverything(), isNotEmpty);
      for (final p in d.papers) {
        expect(p.marks, 10);
      }
    });

    test('a question the student did before is named in their own warnings only', () async {
      final s = await school(shared: false);
      final d = await draftOf(s);
      ins(s.db, 'answers', {'student': bytesOf(d.papers[0].key), 'item': cid(60), 'question': bytesOf(d.papers[0].entries.first.id), 'score': 1, 'marks': 2, 'updated': 1});
      final again = await draftOf(s);
      expect(again.papers[0].warnings.any((w) => w.startsWith('Repeats')), isTrue);
      expect(again.papers[1].warnings.any((w) => w.startsWith('Repeats')), isFalse);
    });
  });

  group('nothing is lost', () {
    List<String> ids(DraftPaper p) => [for (final e in p.entries) e.id];

    test('"swap all" is one change for the school, and one step to undo', () async {
      final s = await school(shared: false);
      final d = await draftOf(s);
      final before = [for (final p in d.papers) ids(p)];
      final sent = queued(s, 'repin').length;
      await d.swapEverything();
      expect(queued(s, 'repin').length, sent + 1, reason: 'one action for every paper together');
      expect([for (final p in d.papers) ids(p)], isNot(before));
      expect(await d.undo(), isTrue);
      expect([for (final p in d.papers) ids(p)], before, reason: 'everything the one tap did is undone');
      expect(d.canUndo, isFalse);
    });

    test('two quick taps swap once, and accepting waits for the swap', () async {
      final s = await school();
      final d = await draftOf(s);
      final first = d.swap(everyone, 0), second = d.swap(everyone, 0);
      d.accept();
      await Future.wait([first, second]);
      expect(workById(s.db, s.access, item)!.draft, isTrue, reason: 'not accepted while the questions were changing');
      expect(await d.undo(), isTrue);
      expect(d.canUndo, isFalse, reason: 'one swap was made');
    });

    test('a colleague changed the questions meanwhile: they are read again, not overwritten', () async {
      final s = await school();
      final d = await draftOf(s);
      expect(await d.fresh([everyone]), isTrue);
      final theirs = jsonEncode([[qid(0), _v, null], [qid(7), _v, null]]);
      s.db.execute('UPDATE assessments SET list = ? WHERE id = ?', [theirs, cid(70)]);
      expect(await d.fresh([everyone]), isFalse);
      expect(ids(d.papers.single), [qid(0), qid(7)], reason: 'shown as they are now');
      expect(await d.fresh([everyone]), isTrue);
    });

    test('accept all names nobody, so the school checks the whole class', () async {
      final s = await school(shared: false);
      final d = await draftOf(s);
      d.accept();
      final v = jsonDecode(s.db.value('SELECT "values" FROM changes ORDER BY rowid DESC LIMIT 1') as String) as Map;
      expect(v['name'], 'accept');
      expect(ResultsAccept.fromBuffer(base64.decode(v['args'] as String)).students, isEmpty);
      expect(workById(s.db, s.access, item)!.draft, isFalse);
    });

    test('making a PDF sends page counts only, never the questions, and only for who may', () async {
      final s = await school();
      (await draftOf(s)).accept();
      final spec = workSpec(s, item)!;
      final lists = queued(s, '"name":"list"').length;
      tellPages(s, spec, {hexOf(cid(100)): 2, hexOf(cid(101)): 2});
      expect(queued(s, '"name":"list"').length, lists, reason: 'printing on a device that is behind cannot bring back old questions');
      expect(queued(s, '"name":"pages"'), hasLength(1));
      expect(workById(s.db, s.access, item)!.pages, 2);
    });
  });

  group('the check page', () {
    testWidgets('same: the questions with answers, each with its marks, and the icons', (t) async {
      final s = await school();
      await pumpPage(t, s, CheckPage(item: item), size: const Size(390, 900));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('question-1')), findsOneWidget);
      expect(find.textContaining('answer '), findsWidgets, reason: 'the answers show');
      for (final tip in ['Swap all', 'Undo swap', 'Hide answers']) {
        expect(find.byTooltip(tip), findsOneWidget, reason: tip);
      }
      expect(find.byTooltip('Swap'), findsWidgets);
      expect(find.byTooltip('Keep'), findsWidgets);
      expect(find.byTooltip('Report'), findsWidgets);
      expect(find.text('Accept'), findsOneWidget);
      await t.tap(find.byTooltip('Hide answers'));
      await t.pumpAndSettle();
      expect(find.textContaining('answer '), findsNothing, reason: 'the rubric is hidden');
      expect(t.takeException(), isNull);
    });

    testWidgets('different: the students, then one student\'s questions, with next and previous', (t) async {
      final s = await school(shared: false);
      await pumpPage(t, s, CheckPage(item: item), size: const Size(390, 900));
      await t.pumpAndSettle();
      expect(find.text('Student 1'), findsOneWidget);
      expect(find.text('Accept all'), findsOneWidget);
      await t.tap(find.text('Student 1'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('question-1')), findsOneWidget);
      expect(find.byTooltip('Next student'), findsOneWidget);
      await t.tap(find.byTooltip('Next student'));
      await t.pumpAndSettle();
      expect(find.text('Student 2'), findsWidgets);
      expect(find.byTooltip('Previous student'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    for (final size in [const Size(320, 700), const Size(390, 844), const Size(1024, 800), const Size(1280, 800)]) {
      for (final text in [1.0, 2.0]) {
        testWidgets('${size.width.toInt()} wide, text size ${text.toInt()}: nothing overflows', (t) async {
          final s = await school(shared: false);
          await pumpPage(t, s, CheckPage(item: item), size: size, text: text);
          await t.pumpAndSettle();
          await t.tap(find.text('Student 1'));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('undo of accepted questions asks first too, and is refused once a page is scanned', (t) async {
      final s = await school();
      final d = await draftOf(s);
      await d.swap(everyone, 0);
      d.accept();
      final list = s.db.value('SELECT list FROM assessments WHERE id = ?', [cid(70)]);
      await pumpPage(t, s, CheckPage(item: item, changing: true), size: const Size(390, 900));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Undo swap'));
      await t.pumpAndSettle();
      expect(find.text('Change accepted questions?'), findsOneWidget);
      await t.tap(find.text('Keep').last);
      await t.pumpAndSettle();
      ins(s.db, 'sheets', {'id': cid(500), 'scan': cid(501), 'item': cid(70), 'student': cid(100), 'page': 1, 'pages': 1, 'cuts': '[]', 'status': 1, 'staff': cid(3), 'created': 1, 'updated': 1});
      await t.tap(find.byTooltip('Undo swap'));
      await t.pumpAndSettle();
      expect(find.textContaining('scanned already'), findsOneWidget);
      expect(s.db.value('SELECT list FROM assessments WHERE id = ?', [cid(70)]), list, reason: 'nothing changed');
      await t.pump(const Duration(seconds: 8));
    });

    testWidgets('changing accepted questions asks first, and is refused once a page is scanned', (t) async {
      final s = await school(accepted: true);
      await draftOf(s);
      await pumpPage(t, s, CheckPage(item: item, changing: true), size: const Size(390, 900));
      await t.pumpAndSettle();
      expect(find.textContaining('papers already printed'), findsWidgets);
      ins(s.db, 'sheets', {'id': cid(500), 'scan': cid(501), 'item': cid(70), 'student': cid(100), 'page': 1, 'pages': 1, 'cuts': '[]', 'status': 1, 'staff': cid(3), 'created': 1, 'updated': 1});
      await t.tap(find.byTooltip('Swap').first);
      await t.pumpAndSettle();
      expect(find.textContaining('scanned already'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 8));
    });
  });

  group('nothing is printed, saved or downloaded by itself', () {
    testWidgets('making a draft, checking it, accepting it and opening the work page save nothing; a tap on PDF saves once', (t) async {
      var saved = 0;
      saveFile = (title, file, bytes) async {
        saved++;
        return true;
      };
      addTearDown(() => saveFile = (a, b, c) async => false);
      final s = await school();
      await pumpPage(t, s, CheckPage(item: item), size: const Size(390, 900));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Swap all'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 8));
      await t.ensureVisible(find.text('Accept'));
      await t.tap(find.text('Accept'));
      await t.pumpAndSettle();
      await pumpPage(t, s, WorkPage(item: item), size: const Size(390, 900));
      await t.pumpAndSettle();
      expect(saved, 0, reason: 'no PDF without a tap');
      await t.runAsync(() async {
        await printWork(s, workSpec(s, item)!, only: {hexOf(cid(100))});
      });
      expect(saved, 1, reason: 'one PDF, because someone asked');
      await t.pump(const Duration(seconds: 8));
    });
  });
}
