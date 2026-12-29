// "Not reviewed" and Comment: the label shows only in a Test school, the Comment sheet checks what it can and queues the action,
// states and the reply show to the sender, a colleague sees that a comment exists, and students and guardians see none of it.
import 'package:eduxal_school/content/comments.dart';
import 'package:eduxal_school/content/compose.dart';
import 'package:eduxal_school/content/pages.dart';
import 'package:eduxal_school/content/question_list.dart';
import 'package:eduxal_school/content/unreviewed.dart';
import 'package:eduxal_school/content/paper_pdf.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:eduxal_school/screens/classes_work.dart';
import 'package:eduxal_school/proto/actions.pb.dart';
import 'package:eduxal_school/sync/school.dart' show plainReason;
import 'package:eduxal_school/ui/scope.dart';
import 'package:eduxal_core/content.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

import 'content_support.dart';

Future<void> topicPage(WidgetTester t, SchoolCtx s, {String tab = 'lessons', Size size = phone, String? shot}) =>
    show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: tab), size: size, shot: shot);

void main() {
  setUpAll(loadFonts);

  group('Not reviewed', () {
    testWidgets('a Test school labels unreviewed lessons and questions, and hides a lesson with no version', (t) async {
      final s = await contentSchool(test: true, can: teacherCan);
      fillTopic(test: true);
      await topicPage(t, s);
      expect(find.text(unreviewedLabel), findsOneWidget, reason: 'only the lesson that is not reviewed');
      expect(find.text('Adding fractions'), findsOneWidget);
      expect(find.text('Subtracting fractions'), findsOneWidget);
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      expect(find.text(unreviewedLabel), findsOneWidget, reason: 'the question nobody reviewed');
      expect(find.text('Question nobody reviewed'), findsOneWidget);
    });

    testWidgets('an ordinary school never shows the label, even if the list says so', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic(test: true);
      await topicPage(t, s);
      expect(find.text(unreviewedLabel), findsNothing);
      await t.tap(find.text('Questions'));
      await t.pumpAndSettle();
      expect(find.text(unreviewedLabel), findsNothing);
    });

    testWidgets('the lesson page and the syllabus carry the label', (t) async {
      final s = await contentSchool(test: true, can: teacherCan);
      fillTopic(test: true);
      await show(t, s, LessonPage(id: hex(lessonB), version: hex(versionB), name: 'Subtracting fractions'));
      expect(find.text(unreviewedLabel), findsOneWidget);
      await show(t, s, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'));
      expect(find.text(unreviewedLabel), findsOneWidget, reason: 'the lesson is reviewed; the label is on the question under it');
      expect(find.descendant(of: find.byType(QuestionCard), matching: find.text(unreviewedLabel)), findsOneWidget);
      await show(t, s, SyllabusPage(subject: hex(mathsSubject), name: 'Mathematics'));
      expect(find.text(unreviewedLabel), findsOneWidget, reason: 'the topic holds a lesson nobody reviewed');
      expect(find.text('2 lessons'), findsOneWidget, reason: 'the lesson with no version is not counted');
      final ordinary = await contentSchool(can: teacherCan);
      await show(t, ordinary, SyllabusPage(subject: hex(mathsSubject), name: 'Mathematics'));
      expect(find.text(unreviewedLabel), findsNothing);
    });

    testWidgets('the topic list already holds the unreviewed questions: papers take them from it once, labelled', (t) async {
      final s = await contentSchool(test: true, can: teacherCan);
      fillTopic(test: true);
      final papers = await composePapers(db: s.db, store: FakeStore(s.id), item: 'i', subject: hex(mathsSubject), topics: [hex(topicId)], students: [Pick(hex(60), 'Amina', '1', '7 Blue')], count: 5);
      final qs = papers.single.questions;
      expect(qs.map((q) => q.id).toSet(), {hex(40), hex(41)}, reason: 'each question once');
      expect(qs.firstWhere((q) => q.id == hex(41)).unreviewed, isTrue);
      expect(qs.firstWhere((q) => q.id == hex(40)).unreviewed, isFalse);
    });
  });

  group('the pickers', () {
    testWidgets('the switch for unreviewed questions is gone; a lesson nobody reviewed is labelled in a Test school only', (t) async {
      for (final test in [true, false]) {
        final s = await contentSchool(test: test, teaches: true, can: teacherCan);
        fillTopic(test: test);
        await show(t, s, const NewWorkPage(homework: false));
        await t.tap(find.byKey(const ValueKey('lesson:null')));
        await t.pumpAndSettle();
        expect(find.text('Subtracting fractions · $unreviewedLabel'), test ? findsOneWidget : findsNothing);
        expect(find.text('Subtracting fractions'), test ? findsNothing : findsWidgets);
        expect(find.text('Gone after Test'), findsNothing, reason: 'a lesson with no version cannot be taught from');
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
        await show(t, s, const NewWorkPage(homework: false, step: 2), strict: false); // the page's own ListTile in a card warns about ink, as before
        expect(find.byKey(const Key('includeUnreviewed')), findsNothing);
        expect(find.textContaining('Include unreviewed'), findsNothing);
        expect(find.textContaining('may not be reviewed yet'), test ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('a paper tells the school which unreviewed versions it used, in a Test school only', (t) async {
      final paper = StudentPaper(student: hex(60), name: 'A', number: '1', klass: '7', questions: [PaperQuestion(hex(41), hex(51), hex(lessonA), Question.of(body('x')), unreviewed: true)]);
      final ordinary = await contentSchool(can: teacherCan);
      await pinUnreviewed(ordinary, [paper]); // would fail on the missing network if it tried
      final test = await contentSchool(test: true, can: teacherCan);
      await pinUnreviewed(test, [StudentPaper(student: hex(60), name: 'A', number: '1', klass: '7', questions: [PaperQuestion(hex(40), hex(50), null, Question.of(body('y')))])]);
      expect(pinUnreviewed(test, [paper]), throwsA(anything), reason: 'it calls the school (there is none here)');
    });
  });

  group('Comment', () {
    testWidgets('the sheet needs a reason and words, counts to 1,000, and Send queues comments.send with the exact version', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      await topicPage(t, s, tab: 'questions');
      expect(find.text('Comment'), findsNWidgets(2), reason: 'one on each question');
      await t.tap(find.byKey(Key('comment:${hex(40)}')));
      await t.pumpAndSettle();
      expect(find.text('0/1000'), findsOneWidget);
      for (final r in commentReasons) {
        expect(find.text(r), findsOneWidget);
      }
      // the question has one part, labelled none: no choice of part
      expect(find.text('Whole question'), findsNothing);
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      expect(find.text('Pick what the comment is about.'), findsOneWidget);
      await t.tap(find.byKey(const Key('reason:0')));
      await t.pumpAndSettle();
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      expect(find.text('Write your comment.'), findsOneWidget);
      await t.enterText(find.byKey(const Key('commentText')), 'The answer should be 3/4.');
      await t.pumpAndSettle();
      expect(find.text('25/1000'), findsOneWidget);
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      final a = lastAction(s, 'comments', 'send', CommentsSend.fromBuffer);
      expect(hexOf(a.item), hex(40));
      expect(hexOf(a.version), hex(50));
      expect(hexOf(a.lesson), hex(lessonA));
      expect(a.kind.toInt(), 1);
      expect(a.reason.toInt(), 0);
      expect(a.body, 'The answer should be 3/4.');
      expect(a.hasPart(), isFalse);
      // it is on this device at once, as Sent, even offline
      expect(s.db.first('SELECT state, delivered FROM comments')!['state'], 0);
      expect(find.text('Your comment'), findsOneWidget);
      expect(find.text('Sent'), findsOneWidget);
    });

    testWidgets('a question with parts asks which part, and the comment says so', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      FakeStore.versions['${hex(40)}/${hex(50)}'] = {
        'stem': 'Two parts',
        'parts': [
          {'label': 'a', 'text': 'First', 'marks': 1, 'answer': 'x', 'rubric': [{'marks': 1, 'point': 'x'}]},
          {'label': 'b', 'text': 'Second', 'marks': 1, 'answer': 'y', 'rubric': [{'marks': 1, 'point': 'y'}]},
        ],
      };
      await topicPage(t, s, tab: 'questions');
      await t.tap(find.byKey(Key('comment:${hex(40)}')));
      await t.pumpAndSettle();
      expect(find.text('Whole question'), findsOneWidget);
      await t.tap(find.byKey(const Key('part:b')));
      await t.tap(find.byKey(const Key('reason:4')));
      await t.enterText(find.byKey(const Key('commentText')), 'Rubric adds up wrongly');
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      final a = lastAction(s, 'comments', 'send', CommentsSend.fromBuffer);
      expect(a.part, 'b');
      expect(a.reason.toInt(), 4);
    });

    testWidgets('a second comment on the same part is stopped on the device, in plain words', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      ins(s.db, 'comments', {'id': id(70), 'kind': 1, 'lesson': id(lessonA), 'item': id(40), 'version': id(50), 'reason': 0, 'body': 'Mine', 'sender': bytesOf(me), 'state': 0, 'test': 0, 'delivered': 1, 'created': now, 'updated': now});
      expect(commentProblem(s, item: hex(40), part: null, body: 'Again', reason: 1), contains('already sent'));
      expect(commentProblem(s, item: hex(40), part: 'a', body: 'Another part', reason: 1), isNull, reason: 'another part is another comment');
      expect(commentProblem(s, item: hex(40), part: 'a', body: 'x' * 1001, reason: 1), contains('1,000'));
      for (var i = 0; i < 20; i++) {
        ins(s.db, 'comments', {'id': id(100 + i), 'kind': 1, 'lesson': id(lessonA), 'item': id(41), 'version': id(51), 'part': 'p$i', 'reason': 0, 'body': 'n$i', 'sender': bytesOf(me), 'state': 4, 'test': 0, 'delivered': 1, 'created': now, 'updated': now});
      }
      expect(commentProblem(s, item: hex(40), part: 'z', body: 'Too many', reason: 1), contains('as many comments as you may today'));
    });

    testWidgets('the sender sees the state and the reply; a colleague only that one exists', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      ins(s.db, 'comments', {'id': id(70), 'kind': 1, 'lesson': id(lessonA), 'item': id(40), 'version': id(50), 'reason': 0, 'body': 'The answer is wrong', 'sender': bytesOf(me), 'state': 2, 'reply': 'Thank you, we will change it.', 'test': 0, 'delivered': 1, 'created': now, 'updated': now});
      ins(s.db, 'comments', {'id': id(71), 'kind': 1, 'lesson': id(lessonA), 'item': id(41), 'version': id(51), 'reason': 1, 'body': 'Unclear', 'sender': id(otherUser), 'state': 1, 'test': 0, 'delivered': 1, 'created': now, 'updated': now});
      await topicPage(t, s, tab: 'questions');
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.byKey(Key('reply:${hex(70)}')), findsOneWidget);
      expect(find.textContaining('Thank you, we will change it.'), findsOneWidget);
      expect(find.text('A colleague already sent a comment about this: seen.'), findsOneWidget);
      expect(find.textContaining('Unclear'), findsNothing, reason: 'what a colleague wrote is not shown, only that it exists');
      expect(find.text('1 comment'), findsNWidgets(2), reason: 'a badge on each question that has comments');
      s.db.execute('UPDATE comments SET state = 3 WHERE id = ?', [id(70)]);
      s.db.touch({'comments'});
      await t.pumpAndSettle();
      expect(find.text('Fixed'), findsOneWidget);
      s.db.execute('UPDATE comments SET state = 4, reply = ? WHERE id = ?', ['We checked: it is right.', id(70)]);
      s.db.touch({'comments'});
      await t.pumpAndSettle();
      expect(find.text('Declined'), findsOneWidget);
      expect(find.textContaining('We checked: it is right.'), findsOneWidget);
    });

    testWidgets('a lesson can be commented on too', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      await show(t, s, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'));
      await t.tap(find.byKey(Key('comment:${hex(lessonA)}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('reason:2')));
      await t.enterText(find.byKey(const Key('commentText')), 'Typo in the second line');
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      final a = lastAction(s, 'comments', 'send', CommentsSend.fromBuffer);
      expect((a.kind.toInt(), hexOf(a.item), hexOf(a.version), a.reason.toInt()), (0, hex(lessonA), hex(versionA), 2));
    });

    testWidgets('students and guardians see no Comment, no states, no badge', (t) async {
      final s = await contentSchool(); // holds nothing
      fillTopic();
      ins(s.db, 'comments', {'id': id(70), 'kind': 1, 'lesson': id(lessonA), 'item': id(40), 'version': id(50), 'reason': 0, 'body': 'x', 'sender': id(otherUser), 'state': 2, 'test': 0, 'delivered': 1, 'created': now, 'updated': now});
      await topicPage(t, s, tab: 'questions');
      expect(find.text('Comment'), findsNothing);
      expect(find.textContaining('colleague'), findsNothing);
      expect(find.textContaining('comment'), findsNothing);
      expect(mayComment(s), isFalse);
      await show(t, s, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'));
      expect(find.text('Comment'), findsNothing);
      expect(find.text('Add'), findsNothing);
    });

    test('the school\'s refusals read in plain words', () {
      for (final code in ['enough_today', 'too_many_open', 'school_enough_today', 'already_sent', 'body_required']) {
        expect(plainReason(code, ''), isNot(contains('_')), reason: code);
      }
    });
  });
}
