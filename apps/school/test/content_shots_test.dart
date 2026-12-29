// Pictures of the lesson, question, comment and editor screens at a phone (390x844) and a wide window (1280x800), written to the
// folder in SHOTS when it is set (the pictures are not kept in the repository). Each render also fails on overflow.
import 'package:eduxal_school/content/pages.dart';
import 'package:eduxal_school/content/question_editor.dart';
import 'package:eduxal_school/content/store.dart';
import 'package:eduxal_school/data/ids.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:flutter_test/flutter_test.dart';

import 'content_support.dart';

void main() {
  setUpAll(loadFonts);
  final sizes = {'phone': phone, 'wide': desk};

  for (final e in sizes.entries) {
    final (name, size) = (e.key, e.value);

    testWidgets('$name: Not reviewed on a lesson and a question list', (t) async {
      final s = await contentSchool(test: true, can: teacherCan, author: teacherOwn);
      fillTopic(test: true);
      await show(t, s, LessonPage(id: hex(lessonB), version: hex(versionB), name: 'Subtracting fractions'), size: size, shot: '$name-not-reviewed-lesson');
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions'), size: size, shot: '$name-not-reviewed-lessons-list');
      await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: size, shot: '$name-not-reviewed-questions');
    });

    testWidgets('$name: the Comment sheet and a comment with its state', (t) async {
      final s = await contentSchool(can: teacherCan);
      fillTopic();
      FakeStore.versions['${hex(40)}/${hex(50)}'] = {
        'stem': r'Add $\frac{1}{2}$ and $\frac{1}{4}$.',
        'parts': [
          {'label': 'a', 'text': 'Work it out', 'marks': 2, 'answer': r'$\frac{3}{4}$', 'rubric': [{'marks': 2, 'point': 'three quarters'}]},
          {'label': 'b', 'text': 'Write it as a decimal', 'marks': 1, 'answer': '0.75', 'rubric': [{'marks': 1, 'point': '0.75'}]},
        ],
      };
      final key = await show(t, s, TopicPage(topic: hex(topicId), name: 'Fractions', tab: 'questions'), size: size);
      await t.tap(find.byKey(Key('comment:${hex(40)}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('reason:0')));
      await t.tap(find.byKey(const Key('part:b')));
      await t.enterText(find.byKey(const Key('commentText')), 'The decimal answer is 0.75, not 0.7.');
      await t.pumpAndSettle();
      await snap(t, key, '$name-comment-sheet');
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      ins(s.db, 'comments', {'id': id(70), 'kind': 1, 'lesson': id(lessonA), 'item': id(41), 'version': id(51), 'reason': 1, 'body': 'Unclear wording', 'sender': id(otherUser), 'state': 1, 'test': 0, 'delivered': 1, 'created': now, 'updated': now});
      s.db.execute("UPDATE comments SET state = 2, reply = 'Thank you, we will change it.' WHERE reason = 0");
      s.db.touch({'comments'});
      await t.pumpAndSettle();
      await snap(t, key, '$name-comment-state');
    });

    testWidgets('$name: the editor with a rubric and its preview, and the lesson list with a School question', (t) async {
      final s = await contentSchool(can: teacherCan, author: teacherOwn);
      fillTopic();
      final key = await show(t, s, QuestionEditorPage(store: FakeStore(s.id), topic: hex(topicId)), size: Size(size.width, 2400));
      await t.enterText(find.byKey(const Key('stem')), r'Add $\frac{1}{2}$ and $\frac{1}{4}$. Give your answer as a fraction.');
      await t.enterText(find.byKey(const Key('marks:0')), '3');
      await t.enterText(find.byKey(const Key('answer:0')), r'$\frac{3}{4}$');
      await t.tap(find.byKey(const Key('addPoint:0')));
      await t.pump();
      await t.enterText(find.byKey(const Key('point:0:0:1')), 'common denominator 4');
      await t.tap(find.byKey(const Key('addPoint:0')));
      await t.pump();
      await t.enterText(find.byKey(const Key('point:0:1:2')), r'the sum is $\frac{3}{4}$');
      await t.enterText(find.byKey(const Key('accept:0:1:2')), '0.75; 3/4');
      await t.tap(find.byKey(const Key('addMistake:0')));
      await t.pump();
      await t.enterText(find.byKey(const Key('mistake:0:0:1')), r'adds the tops and the bottoms: $\frac{2}{6}$');
      await t.tap(find.byKey(const Key('space:0:answer')));
      await t.pump();
      await t.enterText(find.byKey(const Key('before:0')), 'Answer =');
      await t.pumpAndSettle();
      await snap(t, key, '$name-editor-rubric-short');
      await t.tap(find.byKey(const Key('pmarks:0:1:2')));
      await t.enterText(find.byKey(const Key('pmarks:0:1:2')), '2');
      await t.pumpAndSettle();
      await snap(t, key, '$name-editor-rubric');
      await t.tap(find.text('Preview'));
      await t.pumpAndSettle();
      await snap(t, key, '$name-editor-preview');

      // a School question beside the platform's in the lesson
      final s2 = await contentSchool(can: teacherCan, author: teacherOwn);
      fillTopic(extra: [Published(id: hex(80), version: hex(81), lesson: hex(lessonA), kind: 2, marks: 3, difficulty: 1, school: true, author: me)]);
      FakeStore.versions['${hex(80)}/${hex(81)}'] = {
        'stem': r'Add $\frac{1}{2}$ and $\frac{1}{4}$. Give your answer as a fraction.',
        'parts': [
          {'text': '', 'marks': 3, 'answer': r'$\frac{3}{4}$', 'rubric': [{'marks': 1, 'point': 'common denominator 4'}, {'marks': 2, 'point': r'the sum is $\frac{3}{4}$', 'accept': ['0.75', '3/4']}], 'mistakes': [r'adds the tops and the bottoms: $\frac{2}{6}$']},
        ],
      };
      ins(s2.db, 'own_questions', {'id': id(80), 'lesson': id(lessonA), 'kind': 2, 'marks': 3, 'difficulty': 1, 'version': id(81), 'status': 0, 'author': bytesOf(me), 'stem': 'Add 1/2 and 1/4', 'used': 0, 'created': now, 'updated': now});
      await show(t, s2, LessonPage(id: hex(lessonA), version: hex(versionA), name: 'Adding fractions'), size: Size(size.width, 2000), shot: '$name-lesson-school-question');
    });
  }
}
