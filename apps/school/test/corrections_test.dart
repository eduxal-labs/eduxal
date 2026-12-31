// A teacher corrects a question: the checks the school makes (told before saving), what differs between two versions, the rights, the history, a correction
// written on the device first (and sent when there is a connection), what it asks of work that holds an older version, and the choice (keep, use), with papers
// not printed, printed, scanned and marked.
import 'dart:convert';

import 'package:eduxal_school/content/corrections.dart';
import 'package:eduxal_school/content/question_diff.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_school/work/question_news.dart';
import 'package:eduxal_school/work/question_tools.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Icons;

import 'support/class_school.dart';
import 'support/harness.dart' show pumpPage;
import 'support/question_kit.dart';


void main() {
  tearDown(() => contentStoreFor = ContentStore.new);

  group('the checks', () {
    test('a good question has nothing wrong', () => expect(bodyProblems(body('Add 1/2 and 1/4')), isEmpty));
    test('each fault is told in plain words, before saving', () {
      expect(bodyProblems(body('  ')), contains('The question is empty.'));
      expect(bodyProblems(body('Add <b>this</b>')).single, contains('HTML'));
      final marks = body('x')..['parts'][0]['marks'] = 5;
      expect(bodyProblems(marks).single, contains('add up to 2 but the part is worth 5'));
      expect(bodyProblems(body('x', options: ['A'], answer: 0)).single, contains('give 2 to 8 options'));
      expect(bodyProblems(body('x', options: ['A', 'B'], answer: 5)).single, contains('say which option is right'));
      expect(bodyProblems(body('x', options: ['A', 'B'], answer: 1)), isEmpty);
      final none = body('x')..['parts'][0]['rubric'] = [];
      expect(bodyProblems(none).single, contains('1 to 50 marking points'));
      expect(bodyProblems(body('x', points: [(0, 'p')])).join(), contains('needs marks from 1 to 200'));
      expect(bodyProblems({'stem': 'x', 'extra': 1, 'parts': []}), isNotEmpty);
      final two = {...body('x'), 'parts': [body('x', label: 'a')['parts'][0], body('x', label: 'a')['parts'][0]]};
      expect(bodyProblems(two).single, contains('used twice'));
      final noLabel = {...body('x'), 'parts': [body('x')['parts'][0], body('x', label: 'b')['parts'][0]]};
      expect(bodyProblems(noLabel).single, contains('needs a label'));
    });
  });

  group('what differs', () {
    test('plain names of the changes, the same the school writes', () {
      final a = body('Add 1/2 and 1/4');
      expect(changedParts(a, a), isEmpty);
      expect(changedParts(a, body('Add 1/2 and 1/4, corrected')), ['wording']);
      expect(changedParts(a, body('Add 1/2 and 1/4', points: [(3, 'one'), (1, 'two')])), ['marks', 'rubric']);
      expect(changedParts(a, body('Add 1/2 and 1/4', answer: '0.75')), ['answer']);
      expect(changedParts(a, body('Add 1/2 and 1/4', options: ['x', 'y'], answer: 1)), containsAll(['options', 'answer']));
      expect(changesWords(['wording', 'marks']), 'Changed the wording and the marks');
    });
    test('side by side: only what changed is marked', () {
      final rows = diffBodies(body('Add 1/2 and 1/4'), body('Add 1/2 and 1/4, corrected', points: [(3, 'one'), (1, 'two')]));
      expect(rows.where((r) => r.changed).map((r) => r.label), ['Question', 'Marks', 'Marking points']);
      expect(rows.firstWhere((r) => r.label == 'Marks').old, '2 marks');
      expect(rows.firstWhere((r) => r.label == 'Marks').now, '4 marks');
      expect(rows.where((r) => !r.changed).map((r) => r.label), contains('Words'));
    });
  });

  group('who may', () {
    test('a teacher of the subject, and the owner; nobody without the right', () async {
      expect(mayCorrect(await school(), lesson), isTrue);
      expect(mayCorrect(await school(owner: true), lesson), isTrue);
      final none = await school(can: const [('question_fixes', 'list')]);
      expect(mayCorrect(none, lesson), isFalse);
      expect(maySeeVersions(none, lesson), isFalse);
      expect(mayCorrect(await school(), null), isFalse);
    });
    test('judged by the subject of the lesson: a grant on another subject does not count', () async {
      final s = await school(can: const []);
      final other = hexOf(cid(99));
      expect(s.access.can('question_fixes', 'correct', [(scope: 3, object: other)]), isFalse);
    });
  });

  group('a correction', () {
    test('of one of Eduxal\'s questions: written on the device first, kept for offline, sent when there is a connection', () async {
      final s = await school();
      final why = await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Add 1/2 and 1/4, corrected', points: [(3, 'one'), (1, 'two')]), kind: 2, difficulty: 2, base: v1);
      expect(why, isNull);
      final fix = standOf(s.db, q);
      expect(fix.corrected && !fix.isOwn, isTrue);
      expect(fix.version, isNot(v1));
      expect(s.db.value('SELECT marks FROM question_fixes WHERE question = ?', [bytesOf(q)]), 4);
      final h = historyOf(s.db, q);
      expect(h, hasLength(1));
      expect(h.single.parent, v1);
      expect(h.single.changes, ['wording', 'marks', 'rubric']);
      expect(changesWords(h.single.changes), 'Changed the wording, the marks and the marking points');
      expect(kept.versions.containsKey('$q/${fix.version}'), isTrue, reason: 'the new version opens offline at once');
      expect(kept.versions['$q/$v1']!['stem'], 'Add 1/2 and 1/4', reason: 'the old one is untouched');
      expect(sent(s, 'correct'), hasLength(1), reason: 'and it is sent');
    });
    test('of the school\'s own question: a new version of its row', () async {
      final s = await school(own: true);
      expect(await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Own question, corrected')), isNull);
      expect(standOf(s.db, q).isOwn, isTrue);
      expect(hexOf(s.db.value('SELECT version FROM own_questions WHERE id = ?', [bytesOf(q)])), isNot(v1));
      expect(s.db.count('SELECT count(*) FROM question_fixes'), 0);
    });
    test('refused: what is wrong, no right, an archived question', () async {
      final s = await school();
      expect(await correctQuestion(s, question: q, lesson: lesson, body: body(' ')), contains('empty'));
      expect(await correctQuestion(await school(can: const []), question: q, lesson: lesson, body: body('x')), 'You may not change this question.');
      final o = await school(own: true);
      o.db.execute('UPDATE own_questions SET status = 1');
      expect(await correctQuestion(o, question: q, lesson: lesson, body: body('x')), contains('archived'));
      expect(sent(s, 'correct'), isEmpty);
    });
    test('an older version is made current again, as a new version with its words', () async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
      final second = standOf(s.db, q).version!;
      expect(await restoreVersion(s, question: q, lesson: lesson, old: v1), isNull);
      final now = standOf(s.db, q).version!;
      expect(now, isNot(second));
      expect(kept.versions['$q/$now']!['stem'], 'Add 1/2 and 1/4');
      final h = historyOf(s.db, q);
      expect(h, hasLength(2));
      expect(h.first.restored, v1);
      expect(sent(s, 'restore'), hasLength(1));
    });
    test('going back to Eduxal\'s version, and keeping the school\'s when Eduxal publishes a later one', () async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'), base: v1);
      s.db.execute('UPDATE question_fixes SET newer = ?', [cid(210)]);
      expect(standOf(s.db, q).newer, hexOf(cid(210)));
      keepOwn(s, question: q, lesson: lesson);
      expect(standOf(s.db, q).newer, isNull);
      useEduxal(s, question: q, lesson: lesson);
      expect(standOf(s.db, q).corrected, isFalse);
      expect(standOf(s.db, q).fix!['status'], 1);
      expect([sent(s, 'keep_own').length, sent(s, 'use_eduxal').length], [1, 1]);
    });
  });

  group('what a new version asks of work', () {
    test('every piece of work that is not closed and holds an older version is asked, nothing changes by itself', () async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
      final v2 = standOf(s.db, q).version!;
      for (final i in [item, item2]) {
        final n = newsFor(s.db, i);
        expect(n, hasLength(1));
        expect([n.single.asks, n.single.version, n.single.old, n.single.question], [true, v2, v1, q]);
        expect(heldVersions(s.db, i, q).toSet(), {v1}, reason: 'the papers still hold the first version');
      }
      expect(asksCount(s.db), 2);
    });
    test('work that is finished is not asked', () async {
      final s = await school();
      s.db.execute('INSERT INTO results (student, item, kind, score, marker, status, updated, released) VALUES (?, ?, 0, 5, 0, 2, 1, 1)', [cid(100), cid(70)]);
      expect(workClosed(s.db, item), isTrue);
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
      expect(newsFor(s.db, item), isEmpty);
      expect(newsFor(s.db, item2), hasLength(1));
    });
    test('a second correction asks again; the answer to the first is kept', () async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
      final first = newsFor(s.db, item).single;
      expect(chooseVersion(s, first, 1), isNull);
      await correctQuestion(s, question: q, lesson: lesson, body: body('Corrected again'));
      final now = newsFor(s.db, item).single;
      expect(now.asks && now.version != first.version, isTrue);
      expect(s.db.count('SELECT count(*) FROM question_news WHERE item = ?', [cid(70)]), 2, reason: 'what was chosen stays in the record');
    });
  });

  group('the choice', () {
    Future<(SchoolCtx, News)> ready() async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected', points: [(3, 'one'), (1, 'two')]));
      return (s, newsFor(s.db, item).single);
    }

    test('Keep changes nothing and says who and when', () async {
      final (s, n) = await ready();
      expect(chooseVersion(s, n, 1), isNull);
      final now = newsFor(s.db, item).single;
      expect([now.state, now.who, now.at != null], [1, me, true]);
      expect(heldVersions(s.db, item, q).toSet(), {v1});
      expect(sent(s, 'choose'), hasLength(1));
    });

    test('Use puts the new version on the papers that are not printed or are printed, and not on one with a page scanned or a mark', () async {
      final (s, n) = await ready();
      // student 100: a page scanned; 101: marked; 102: printed (it has its page count) and nothing else; 103, 104: also printed
      s.db.execute('INSERT INTO sheets (id, scan, item, student, status, staff, created, updated) VALUES (?, ?, ?, ?, 1, ?, 1, 1)', [cid(900), cid(900), cid(70), cid(100), bytesOf(me)]);
      s.db.execute('INSERT INTO results (student, item, kind, score, marker, status, updated) VALUES (?, ?, 0, 5, 0, 1, 1)', [cid(101), cid(70)]);
      s.db.execute('UPDATE picks SET pages = NULL WHERE student = ? AND item = ?', [cid(104), cid(70)]);
      expect(paperCounts(s.db, item), (printed: 4, scanned: 2, total: 5), reason: 'four were printed or scanned; the fifth was never printed');
      expect(chooseVersion(s, n, 2), isNull);
      final lists = {for (final r in s.db.select('SELECT student, list, pages FROM picks WHERE item = ?', [cid(70)])) hexOf(r['student']): (jsonDecode(r['list'] as String) as List).first[1] as String};
      for (final i in [100, 101]) {
        expect(lists[hexOf(cid(i))], v1, reason: 'a paper with a page scanned or a mark keeps its version');
      }
      for (final i in [102, 103, 104]) {
        expect(lists[hexOf(cid(i))], n.version);
      }
      expect(s.db.value('SELECT pages FROM picks WHERE student = ? AND item = ?', [cid(102), cid(70)]), isNull, reason: 'its page count is forgotten: it is printed again');
      expect((jsonDecode(s.db.value('SELECT list FROM assessments WHERE id = ?', [cid(70)]) as String) as List).first[1], n.version);
      expect(heldVersions(s.db, item2, q).toSet(), {v1}, reason: 'another piece of work is not touched');
      expect(newsFor(s.db, item).single.state, 2);
    });

    test('changed until the work is finished: use, then keep puts the first version back', () async {
      final (s, n) = await ready();
      chooseVersion(s, n, 2);
      expect(chooseVersion(s, newsFor(s.db, item).single, 1), isNull);
      expect(heldVersions(s.db, item, q).toSet(), {v1});
      s.db.execute('INSERT INTO results (student, item, kind, score, marker, status, updated, released) VALUES (?, ?, 0, 5, 0, 2, 1, 1)', [cid(100), cid(70)]);
      expect(chooseVersion(s, newsFor(s.db, item).single, 2), contains('finished'));
    });
    test('it shows on the device at once, before the school has answered', () async {
      final (s, n) = await ready();
      chooseVersion(s, n, 2);
      expect(heldVersions(s.db, item, q).toSet(), {n.version});
      expect(sent(s, 'choose'), hasLength(1), reason: 'queued for the school');
    });
  });

  banner();

  group('the screens', () {
    testWidgets('the work page says plainly that a question changed, only to who may choose', (t) async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
      await pumpPage(t, s, NewsBanner(item: item));
      expect(find.byKey(const Key('newsNote')), findsOneWidget);
      expect(find.text('See the change and choose'), findsOneWidget);
      final other = await school(can: const [('question_fixes', 'correct')]);
      await correctQuestion(other, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
      await pumpPage(t, other, NewsBanner(item: item));
      expect(find.byKey(const Key('newsNote')), findsNothing, reason: 'not shown to someone who may not choose');
    });

    testWidgets('the choice: old and new side by side, two buttons, and the message about printing again', (t) async {
      final s = await school();
      await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected', points: [(3, 'one'), (1, 'two')]));
      await pumpPage(t, s, QuestionNewsPage(item: item), size: const Size(390, 1800));
      await t.pumpAndSettle();
      expect(find.text('The version it has'), findsWidgets);
      expect(find.text('The new version'), findsWidgets);
      expect(find.text('Use the new version'), findsOneWidget);
      expect(find.text('Keep the version it has'), findsOneWidget);
      expect(find.textContaining('printed again'), findsOneWidget);
      await t.tap(find.byKey(Key('use-$q')));
      await t.pumpAndSettle();
      expect(find.byKey(Key('chosen-$q')), findsOneWidget);
      expect(heldVersions(s.db, item, q).toSet(), isNot({v1}));
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('the edit button is there for who may correct, and not for who may not', (t) async {
      final s = await school();
      await pumpPage(t, s, QuestionTools(question: q, lesson: lesson, version: v1));
      expect(find.byKey(Key('edit-$q')), findsOneWidget);
      expect(t.getSize(find.byKey(Key('edit-$q'))).shortestSide, greaterThanOrEqualTo(44));
      final none = await school(can: const [('question_fixes', 'list')]);
      await pumpPage(t, none, QuestionTools(question: q, lesson: lesson, version: v1));
      expect(find.byKey(Key('edit-$q')), findsNothing);
    });
  });
}

void banner() {
  testWidgets('the notice goes away when the choice is made', (t) async {
    final s = await school();
    await correctQuestion(s, question: q, lesson: lesson, parent: v1, body: body('Corrected'));
    await pumpPage(t, s, NewsBanner(item: item));
    expect(find.byKey(const Key('newsNote')), findsOneWidget);
    chooseVersion(s, newsFor(s.db, item).single, 1);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('newsNote')), findsNothing);
    await t.pump(const Duration(seconds: 5));
  });
}
