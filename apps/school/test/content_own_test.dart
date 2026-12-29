// The school's own questions with a rubric: the editor (rubric total, Preview, pictures, Save), what a save builds and keeps, the
// label School beside the platform's questions, who may Edit, Archive, Restore and Delete (and the in_use fallback), use on papers,
// the marking scheme, and what students and guardians never see.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eduxal_core/content.dart';
import 'package:eduxal_school/content/compose.dart';
import 'package:eduxal_school/content/own_questions.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/content/pages.dart';
import 'package:eduxal_school/content/question_editor.dart';
import 'package:eduxal_school/content/question_list.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/ui/scope.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

import 'content_support.dart';

const tall = Size(390, 3600);
final png = Uint8List.fromList(base64.decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));

Future<void> editor(WidgetTester t, SchoolCtx s, {Published? existing, Size size = tall, String? shot}) =>
    show(t, s, QuestionEditorPage(store: FakeStore(s.id), topic: hex(topicId), existing: existing), size: size, shot: shot);

Future<void> typeIn(WidgetTester t, String key, String text) async {
  await t.enterText(find.byKey(Key(key)), text);
  await t.pump();
}

/// Fills a valid question: a stem, 3 marks, a model answer and two points that add up.
Future<void> fillValid(WidgetTester t) async {
  await typeIn(t, 'stem', r'Add $\frac{1}{2}$ and $\frac{1}{4}$.');
  await typeIn(t, 'marks:0', '3');
  await typeIn(t, 'answer:0', r'$\frac{3}{4}$');
  await t.tap(find.byKey(const Key('addPoint:0')));
  await t.pump();
  await typeIn(t, 'point:0:0:1', 'common denominator 4');
  await t.tap(find.byKey(const Key('addPoint:0')));
  await t.pump();
  await typeIn(t, 'point:0:1:2', 'the sum is three quarters');
  await typeIn(t, 'pmarks:0:1:2', '2');
  await typeIn(t, 'accept:0:1:2', '0.75; 3/4');
}

void main() {
  setUpAll(loadFonts);

  group('the editor', () {
    testWidgets('marking points must add up to the part\'s marks, with a running total and a plain error', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      await editor(t, s);
      await typeIn(t, 'marks:0', '3');
      await t.tap(find.byKey(const Key('addPoint:0')));
      await t.pump();
      await typeIn(t, 'point:0:0:1', 'common denominator 4');
      expect(find.text('Points add up to 1, but this part is worth 3.'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Part: Points add up to 1, but this part is worth 3.'), findsNothing, reason: 'a single part is not called Part');
      expect(find.text('Points add up to 1, but this part is worth 3.'), findsNWidgets(2), reason: 'under the points and in the list of what to fix');
      expect(find.text('Write the question.'), findsOneWidget);
      expect(queued(s).where((q) => q.$1 == 'own_questions'), isEmpty, reason: 'nothing is saved while it does not hold up');
      await t.tap(find.byKey(const Key('addPoint:0')));
      await t.pump();
      await typeIn(t, 'pmarks:0:1:2', '2');
      expect(find.text('Points add up to 3 of 3 marks.'), findsOneWidget);
    });

    testWidgets('Preview shows the question as the student sees it, then with the answer, rubric and mistakes', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      await editor(t, s);
      await fillValid(t);
      await t.tap(find.byKey(const Key('addMistake:0')));
      await t.pump();
      await typeIn(t, 'mistake:0:0:1', 'adds the tops and the bottoms: 2/6');
      await t.tap(find.text('Preview'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('preview')), findsOneWidget);
      expect(find.text('WHAT THE STUDENT SEES'), findsOneWidget);
      expect(find.text('WITH THE ANSWER'), findsOneWidget);
      expect(find.byType(QuestionView), findsNWidgets(2));
      expect(find.textContaining('Answer:', findRichText: true), findsOneWidget, reason: 'only the second copy shows the answer');
      expect(find.textContaining('also accept 0.75, 3/4', findRichText: true), findsOneWidget);
      expect(find.textContaining('adds the tops and the bottoms', findRichText: true), findsOneWidget);
    });

    testWidgets('Save sends own_questions.add with ids made here, the body in the content format, and keeps the body on the device', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      final sent = <(String, String)>[];
      pickPicture = () async => (bytes: png, type: 'image/png', name: 'square.png');
      putPicture = (school, id, bytes, type) async => sent.add((id, type));
      addTearDown(() {
        pickPicture = pickPicture; // restored below
      });
      await editor(t, s);
      await fillValid(t);
      await t.tap(find.byKey(const Key('difficulty:4')));
      await t.tap(find.byKey(const Key('picture')));
      await t.pumpAndSettle();
      expect(sent, hasLength(1));
      final pic = sent.single.$1;
      expect(pic, matches(RegExp(r'^[0-9a-f]{24}$')));
      await typeIn(t, 'alt:$pic', 'a square');
      await t.tap(find.byKey(const Key('space:0:answer')));
      await t.pump();
      await typeIn(t, 'before:0', 'Answer =');
      await t.tap(find.byKey(const Key('space:0:lines')));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final a = lastAction(s, 'own_questions', 'add', OwnQuestionsAdd.fromBuffer);
      expect(a.id, hasLength(12));
      expect(a.version, hasLength(12));
      expect(a.id, isNot(a.version));
      expect(hexOf(a.lesson), hex(lessonA));
      expect(a.kind.toInt(), 2);
      expect(a.difficulty.toInt(), 4);
      final b = jsonDecode(a.body) as Map<String, dynamic>;
      expect(b['stem'], r'Add $\frac{1}{2}$ and $\frac{1}{4}$.');
      expect(b['figures'], [pic]);
      expect(b['media'], {
        pic: {'kind': 'image', 'type': 'image/png', 'alt': 'a square'},
      });
      final part = (b['parts'] as List).single as Map;
      expect(part.containsKey('label'), isFalse, reason: 'one part with no label is a question without sub-parts');
      expect(part['marks'], 3);
      expect(part['answer'], r'$\frac{3}{4}$');
      expect(part['rubric'], [
        {'marks': 1, 'point': 'common denominator 4'},
        {
          'marks': 2,
          'point': 'the sum is three quarters',
          'accept': ['0.75', '3/4'],
        },
      ]);
      expect(part['space'], [
        {'kind': 'answer', 'before': 'Answer ='},
        {'kind': 'lines', 'lines': 4},
      ]);
      // the body is on the device at once, under the question and its version, and the row shows with its metadata
      expect(FakeStore.kept['${hexOf(a.id)}/${hexOf(a.version)}'], b);
      final row = s.db.first('SELECT * FROM own_questions')!;
      expect((row['marks'], row['difficulty'], row['kind'], row['stem'], row['status']), (3, 4, 2, r'Add $\frac{1}{2}$ and $\frac{1}{4}$.', 0));
      expect(hexOf(row['author']), me);
      expect(Question.of(b).marks, 3);
    });

    testWidgets('a choice part needs two options and the right one; the rubric is filled in for it', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      await editor(t, s);
      await typeIn(t, 'stem', 'Which is bigger?');
      await t.tap(find.byKey(const Key('choices:0')));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Every option needs words.'), findsOneWidget);
      expect(find.text('Pick the correct option.'), findsOneWidget);
      await typeIn(t, 'option:0:0:2', r'$\frac{3}{4}$');
      await typeIn(t, 'option:0:1:2', r'$\frac{2}{3}$');
      await t.tap(find.byKey(const Key('correct:0:0')));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final b = jsonDecode(lastAction(s, 'own_questions', 'add', OwnQuestionsAdd.fromBuffer).body) as Map;
      final part = (b['parts'] as List).single as Map;
      expect(jsonEncode([part['options'], part['answer'], part['rubric']]), jsonEncode([[r'$\frac{3}{4}$', r'$\frac{2}{3}$'], 0, [{'marks': 1, 'point': 'Option A'}]]));
    });

    testWidgets('several parts need their own labels, and the marks of the question are their sum', (t) async {
      final d = OwnDraft(parts: [
        DraftPart(label: 'a', marks: 2, answer: 'x', rubric: [DraftPoint(marks: 2, point: 'x')]),
        DraftPart(label: 'a', marks: 1, answer: 'y', rubric: [DraftPoint(marks: 1, point: 'y')]),
      ])..stem = 'Two parts';
      expect(d.problems(), ['The label a is used twice.']);
      d.parts[1].label = 'b';
      expect(d.problems(), isEmpty);
      expect(d.marks, 3);
      expect(OwnDraft.of(d.toBody()).toBody(), d.toBody(), reason: 'what is saved opens again unchanged');
    });

    testWidgets('Edit opens the saved question and saves a new version of the same question', (t) async {
      final s = await contentSchool(can: teacherCan, author: teacherOwn);
      fillTopic();
      FakeStore.versions['${hex(80)}/${hex(81)}'] = body('Old stem', mistakes: ['adds the bottoms']);
      ins(s.db, 'own_questions', {'id': id(80), 'lesson': id(lessonA), 'kind': 2, 'marks': 3, 'difficulty': 3, 'version': id(81), 'status': 0, 'author': bytesOf(me), 'stem': 'Old stem', 'used': 0, 'created': now, 'updated': now});
      await editor(t, s, existing: Published(id: hex(80), version: hex(81), lesson: hex(lessonA), kind: 2, marks: 3, difficulty: 3, school: true, author: me));
      expect(find.text('Old stem'), findsOneWidget);
      expect(find.text('adds the bottoms'), findsOneWidget);
      await typeIn(t, 'stem', 'New stem');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final a = lastAction(s, 'own_questions', 'edit', OwnQuestionsEdit.fromBuffer);
      expect(hexOf(a.id), hex(80));
      expect(hexOf(a.version), isNot(hex(81)), reason: 'a new version; the old stays');
      expect((jsonDecode(a.body) as Map)['stem'], 'New stem');
      expect(a.difficulty.toInt(), 3);
      expect(FakeStore.versions['${hex(80)}/${hex(81)}']!['stem'], 'Old stem');
      expect(s.db.first('SELECT stem, version FROM own_questions')!['stem'], 'New stem');
    });
  });

  group('the lists', () {
    Published own(int n, {String stem = 'School question', bool archived = false, int author = 1, bool used = false}) => Published(id: hex(n), version: hex(n + 1), lesson: hex(lessonA), kind: 2, marks: 3, difficulty: 1, school: true, author: hex(author), stem: stem);

    Future<SchoolCtx> withOwn({bool test = false, bool owner = false, Map<String, List<String>> can = const {}, Map<String, List<String>> author = const {}, bool used = false, int authorId = 1}) async {
      final s = await contentSchool(can: can, author: author, test: test, owner: owner);
      fillTopic(test: test, extra: [own(80)]);
      FakeStore.versions['${hex(80)}/${hex(81)}'] = body('School question', mistakes: ['adds the tops and the bottoms']);
      ins(s.db, 'own_questions', {'id': id(80), 'lesson': id(lessonA), 'kind': 2, 'marks': 3, 'difficulty': 1, 'version': id(81), 'status': 0, 'author': id(authorId), 'stem': 'School question', 'used': used ? 1 : 0, 'created': now, 'updated': now});
      return s;
    }

    testWidgets('a school question shows beside the platform\'s with the label School, in the lesson and in the topic', (t) async {
      final s = await withOwn(can: teacherCan, author: teacherOwn);
      await show(t, s, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'), size: const Size(390, 2400));
      expect(find.text('School'), findsOneWidget);
      expect(find.text('School question'), findsOneWidget);
      expect(find.text('Approved question'), findsOneWidget);
      expect(find.textContaining('adds the tops and the bottoms', findRichText: true), findsOneWidget, reason: 'staff see the common mistakes');
      expect(find.byKey(const Key('addQuestion')), findsOneWidget);
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.text('School'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('the author sees Edit, Archive and Delete; a colleague who teaches the subject only sees and uses it', (t) async {
      final s = await withOwn(can: teacherCan, author: teacherOwn);
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      for (final k in ['Edit', 'Archive', 'Delete']) {
        expect(find.byKey(Key('own:$k')), findsOneWidget, reason: k);
      }
      final colleague = await withOwn(can: teacherCan, author: teacherOwn, authorId: otherUser);
      await show(t, colleague, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.text('School question'), findsOneWidget);
      for (final k in ['Edit', 'Archive', 'Delete']) {
        expect(find.byKey(Key('own:$k')), findsNothing, reason: k);
      }
      final head = await withOwn(can: headCan, authorId: otherUser);
      await show(t, head, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      for (final k in ['Edit', 'Archive', 'Delete']) {
        expect(find.byKey(Key('own:$k')), findsOneWidget, reason: '$k for a head');
      }
      final owner = await withOwn(owner: true, authorId: otherUser);
      await show(t, owner, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.byKey(const Key('own:Edit')), findsOneWidget);
    });

    testWidgets('Delete is only offered for a question nobody used', (t) async {
      final s = await withOwn(can: teacherCan, author: teacherOwn, used: true);
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.byKey(const Key('own:Archive')), findsOneWidget);
      expect(find.byKey(const Key('own:Delete')), findsNothing);
    });

    testWidgets('when the school says in_use, Delete offers Archive instead', (t) async {
      final s = await withOwn(can: teacherCan, author: teacherOwn);
      final row = s.db.first('SELECT * FROM own_questions')!;
      outcomeOf = (s, table, action) async {
        // the school refuses, and what was undone on the device comes back
        s.db.execute('INSERT INTO own_questions (${row.keys.map((k) => '"$k"').join(',')}) VALUES (${row.keys.map((_) => '?').join(',')})', row.values.toList());
        s.db.touch({'own_questions'});
        return 'in_use';
      };
      addTearDown(() => outcomeOf = changeOutcome);
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      await t.tap(find.byKey(const Key('own:Delete')));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete').last);
      await t.pumpAndSettle();
      expect(queued(s).where((q) => q.$2 == 'delete'), hasLength(1));
      expect(find.text('This question was used'), findsOneWidget);
      expect(find.textContaining('Archive it instead'), findsOneWidget);
      await t.tap(find.text('Archive').last);
      await t.pumpAndSettle();
      expect(queued(s).where((q) => q.$2 == 'archive'), hasLength(1));
      expect(s.db.first('SELECT status FROM own_questions')!['status'], 1);
      expect(find.byKey(ValueKey('q:${hex(80)}')), findsNothing, reason: 'an archived question is no longer offered as a question');
    });

    testWidgets('an archived question can be restored by the author', (t) async {
      final s = await withOwn(can: teacherCan, author: teacherOwn);
      s.db.execute('UPDATE own_questions SET status = 1');
      s.db.touch({'own_questions'});
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.byKey(ValueKey('q:${hex(80)}')), findsNothing);
      expect(find.text('Restore'), findsOneWidget);
      await t.tap(find.text('Restore'));
      await t.pumpAndSettle();
      expect(queued(s).where((q) => q.$2 == 'restore'), hasLength(1));
      expect(find.text('Restore'), findsNothing);
      expect(find.byKey(ValueKey('q:${hex(80)}')), findsOneWidget);
      expect(find.text('School question'), findsWidgets);
    });

    testWidgets('students and guardians have no Add, no school questions and no answers', (t) async {
      final s = await withOwn(); // holds nothing, and its device has no rows of the school's questions
      s.db.execute('DELETE FROM own_questions');
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.text('School question'), findsNothing);
      expect(find.text('School'), findsNothing);
      expect(find.text('Add'), findsNothing);
      expect(find.byKey(const Key('own:Edit')), findsNothing);
      await show(t, s, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'), size: const Size(390, 2400));
      expect(find.byKey(const Key('addQuestion')), findsNothing);
      expect(mayAddOwn(s, lessonChain(s, hex(lessonA))), isFalse);
    });

    testWidgets('a question written offline shows at once, before the school has sent it back', (t) async {
      final s = await contentSchool(can: teacherCan, author: teacherOwn);
      fillTopic();
      final (qid, version) = await addOwn(s, FakeStore(s.id), lesson: hex(lessonA), draft: OwnDraft(stem: 'Written on the bus', parts: [DraftPart(answer: 'x', rubric: [DraftPoint(point: 'x')])]));
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: const Size(390, 2400));
      expect(find.text('Written on the bus'), findsOneWidget);
      expect(find.text('School'), findsOneWidget);
      expect(find.byKey(const Key('own:Edit')), findsOneWidget);
      expect(FakeStore.kept.keys, contains('$qid/$version'));
    });
  });

  group('on papers', () {
    testWidgets('the paper picks school questions from the topic list, pinned by version, and use is told to the school', (t) async {
      final s = await contentSchool(can: teacherCan, author: teacherOwn);
      fillTopic(extra: [Published(id: hex(80), version: hex(81), lesson: hex(lessonA), kind: 2, marks: 3, difficulty: 1, school: true, author: me)]);
      FakeStore.versions['${hex(80)}/${hex(81)}'] = body('School question');
      ins(s.db, 'own_questions', {'id': id(80), 'lesson': id(lessonA), 'kind': 2, 'marks': 3, 'difficulty': 1, 'version': id(81), 'status': 0, 'author': bytesOf(me), 'stem': 'School question', 'used': 0, 'created': now, 'updated': now});
      final papers = await composePapers(db: s.db, store: FakeStore(s.id), item: 'i', subject: hex(mathsSubject), topics: [hex(topicId)], students: [Pick(hex(60), 'Amina', '1', '7 Blue')], count: 5);
      final mine = papers.single.questions.firstWhere((q) => q.id == hex(80));
      expect((mine.version, mine.school), (hex(81), true));
      // the page code pins the version, exactly as for a platform question
      expect(questionCode(mine.id, mine.version).sublist(13), bytesOf(hex(81)));
      useOwn(s, [for (final q in papers.single.questions) if (q.school) (id: q.id, version: q.version)]);
      final u = lastAction(s, 'own_questions', 'use', OwnQuestionsUse.fromBuffer);
      expect((hexOf(u.id), hexOf(u.version)), (hex(80), hex(81)));
      expect(queued(s).where((q) => q.$2 == 'use'), hasLength(1), reason: 'once for each question');
      // archived on this device: it is not offered
      s.db.execute('UPDATE own_questions SET status = 1');
      final again = await composePapers(db: s.db, store: FakeStore(s.id), item: 'i', subject: hex(mathsSubject), topics: [hex(topicId)], students: [Pick(hex(60), 'Amina', '1', '7 Blue')], count: 5);
      expect(again.single.questions.any((q) => q.id == hex(80)), isFalse);
    });

    testWidgets('the marking scheme shows the school\'s rubric, other answers to accept and common mistakes', (t) async {
      final q = PaperQuestion(hex(80), hex(81), hex(lessonA), Question.of(body('Add one half and one quarter', mistakes: ['adds the tops and the bottoms: 2/6'])), school: true);
      final pdf = await t.runAsync(
        () => buildScheme(PaperInfo(school: 'Test school', title: 'Fractions', subject: 'Mathematics', item: hex(5)), [
          StudentPaper(student: hex(60), name: 'A', number: '1', klass: '7', questions: [q]),
        ], FakeStore('s')),
      );
      final dir = Directory.systemTemp.createTempSync('scheme');
      File('${dir.path}/s.pdf').writeAsBytesSync(pdf!);
      final r = await t.runAsync(() => Process.run('pdftotext', ['-layout', '${dir.path}/s.pdf', '-']));
      final text = (r!.stdout as String).replaceAll(RegExp(r'\s+'), ' ');
      expect(text, contains('School question'));
      expect(text, contains('a common denominator'));
      expect(text, contains('the sum is three quarters'));
      expect(text, contains('also accept 0.75'));
      expect(text, contains('Common mistakes (no marks): adds the tops and the bottoms: 2/6'));
      expect(text, contains('Answer: three quarters'));
    });
  });
}
